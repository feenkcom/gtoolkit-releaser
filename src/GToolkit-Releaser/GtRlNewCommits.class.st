Class {
	#name : #GtRlNewCommits,
	#superclass : #Object,
	#instVars : [
		'repository',
		'newCommits'
	],
	#category : #'GToolkit-Releaser'
}

{ #category : #accessing }
GtRlNewCommits >> addCommit: aCommit [
	newCommits add: aCommit.
]

{ #category : #converting }
GtRlNewCommits >> asJsonObjects [
	"Answer a dictionary for every commit that can be written as JSON.
	Every commit tells its repository and its URL, so that the dictionaries can be used on their own."

	^ newCommits collect: [ :each | self jsonObjectFor: each ] as: Array
]

{ #category : #converting }
GtRlNewCommits >> fileFromHeader: aHeader lines: lines [
	| editType hunkIndex file patch path half |
	editType := 'edit'.
	hunkIndex := (lines detect: [ :each | each beginsWith: '@@' ] ifNone: [ nil ])
			ifNil: [ lines size + 1 ]
			ifNotNil: [ :each | lines indexOf: each ].	"Without renames, the header is: diff --git a/<path> b/<path>"
	half := (aHeader size - 'diff --git a/ b/' size) // 2.
	path := aHeader
			copyFrom: 'diff --git a/' size + 1
			to: 'diff --git a/' size + half.
	(lines first: hunkIndex - 1)
		do: [ :each | 
			(each beginsWith: 'new file mode') ifTrue: [ editType := 'add' ].
			(each beginsWith: 'deleted file mode') ifTrue: [ editType := 'delete' ].
			(each beginsWith: 'rename to ')
				ifTrue: [ editType := 'rename'.
					path := each allButFirst: 'rename to ' size ] ].
	file := Dictionary new
			at: 'path' put: path;
			at: 'editType' put: editType;
			yourself.
	hunkIndex <= lines size
		ifTrue: [ patch := String lf join: (lines allButFirst: hunkIndex - 1).
			patch size > self maximumPatchSize
				ifTrue: [ patch := patch first: self maximumPatchSize.
					file at: 'patchTruncated' put: true ].
			file at: 'patch' put: patch ].
	^ file
]

{ #category : #converting }
GtRlNewCommits >> filesFromGitDiffLines: lines [
	"Split the unified diff of git into files: path, editType (add, edit, delete or rename) and patch, which starts with the first hunk. Binary files have no patch."

	| files current |
	files := OrderedCollection new.
	lines
		do: [ :line | 
			(line beginsWith: 'diff --git ')
				ifTrue: [ current := OrderedCollection new.
					files add: line -> current ]
				ifFalse: [ current ifNotNil: [ current add: line ] ] ].
	^ files
		collect: [ :each | self fileFromHeader: each key lines: each value ]
		as: Array
]

{ #category : #converting }
GtRlNewCommits >> filesOfCommit: aCommit [
	"Answer the changed files of the commit with their diffs. Without a git repository, there are no files."

	^ self filesFromGitDiffLines: (self gitShowLinesOf: aCommit)
]

{ #category : #json }
GtRlNewCommits >> gitShowLinesOf: aCommit [
	"Answer the lines of `git show --patch` of the commit.
	Repositories that run a git command line answer them directly. Libgit repositories, used by releases, have no such command, so I run git in their location. Without any of them, there are no lines."

	| repo arguments |
	repo := aCommit repository.
	arguments := {'show'.
			'--format='.
			'--no-color'.
			'-m'.
			'--first-parent'.
			'--patch'.
			aCommit id asString}.
	(repo respondsTo: #runGitWithArgs:)
		ifTrue: [ ^ repo runGitWithArgs: arguments ].
	(repo respondsTo: #location) ifFalse: [ ^ #() ].
	^ IceGitCliPlatform current executor
		repository: repo;
		runGitWithArgs: arguments for: #gitShowLinesOf:
]

{ #category : #accessing }
GtRlNewCommits >> initialize [
	newCommits := OrderedCollection new.
]

{ #category : #converting }
GtRlNewCommits >> jsonObjectFor: aCommit [
	"The dates use ISO 8601 and the ids are complete."

	^ Dictionary new
		at: 'repository' put: self repositoryName;
		at: 'repositoryUrl' put: self webUrl;
		at: 'id' put: aCommit id asString;
		at: 'url' put: self webUrl , '/commit/' , aCommit id asString;
		at: 'author' put: aCommit author asString;
		at: 'date' put: aCommit datetime asDateAndTime printString;
		at: 'message' put: aCommit comment asString;
		at: 'files' put: (self filesOfCommit: aCommit);
		yourself
]

{ #category : #accessing }
GtRlNewCommits >> maximumPatchSize [
	"Longer patches of a file are cut, as they would make the JSON huge."

	^ 100000
]

{ #category : #accessing }
GtRlNewCommits >> newCommits [
	^ newCommits
]

{ #category : #accessing }
GtRlNewCommits >> newCommits: anObject [
	newCommits := anObject
]

{ #category : #accessing }
GtRlNewCommits >> remoteUrl [
	"The URL of the remote of the repository, as Iceberg knows it."

	^ repository remotes anyOne url
]

{ #category : #accessing }
GtRlNewCommits >> repository [
	^ repository
]

{ #category : #accessing }
GtRlNewCommits >> repository: anObject [
	repository := anObject
]

{ #category : #accessing }
GtRlNewCommits >> repositoryName [
	"The owner and the name of the repository, e.g. feenkcom/gtoolkit"

	^ '/' join: ((self webUrl splitOn: $/) last: 2)
]

{ #category : #accessing }
GtRlNewCommits >> webUrl [
	"The browsable URL of the repository, e.g. https://github.com/feenkcom/gtoolkit"

	| url |
	url := self remoteUrl withoutSuffix: '.git'.
	url := url copyReplaceAll: 'git@' with: 'https://'.
	^ url copyReplaceAll: 'com:' with: 'com/'
]
