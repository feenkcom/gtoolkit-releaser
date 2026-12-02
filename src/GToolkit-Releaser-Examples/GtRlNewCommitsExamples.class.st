"
I show how {{gtClass:GtRlReleaserExportWorkflow}} writes the new commits of a release to `newcommits.json`. The file is archived by the Jenkins build and read by the Jenkins client.
"
Class {
	#name : #GtRlNewCommitsExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #examples }
GtRlNewCommitsExamples >> gitCommandLineDiff [
	<gtExample>
	<return: #Array>
	| directory repository commit files executor |
	"Skipped on Windows: spawning git fails there on CI (GtExternalProcessFailedToStart), see feenkcom/gtoolkit#5342."
	Smalltalk os isWindows ifTrue: [ ^ #() ].
	directory := FileReference newTempFilePrefix: 'gt-rl-newcommits-' suffix: ''.
	directory ensureCreateDirectory.
	[ repository := GtRlLocatedStubRepository new
			name: 'temporary';
			location: directory;
			yourself.
	executor := IceGitCliPlatform current executor.
	executor repository: repository.
	executor runGitWithArgs: #('init' '--quiet') for: #init.
	directory / 'a.txt' writeStreamDo: [ :stream | stream nextPutAll: 'old' ].
	executor runGitWithArgs: #('add' 'a.txt') for: #add.
	executor
		runGitWithArgs: #('-c' 'user.name=Jane Doe' '-c' 'user.email=jane@example.com' 'commit' '--quiet' '-m' 'first')
		for: #commit.
	(directory / 'a.txt') ensureDelete.
	directory / 'a.txt' writeStreamDo: [ :stream | stream nextPutAll: 'new' ].
	executor runGitWithArgs: #('add' 'a.txt') for: #add.
	executor
		runGitWithArgs: #('-c' 'user.name=Jane Doe' '-c' 'user.email=jane@example.com' 'commit' '--quiet' '-m' 'second')
		for: #commit.
	commit := GtRlStubCommit new
			id: (executor runGitWithArgs: #('rev-parse' 'HEAD') for: #revParse) first;
			author: 'Jane Doe';
			comment: 'second';
			datetime: DateAndTime now;
			repository: repository;
			yourself.
	self assert: (repository respondsTo: #runGitWithArgs:) not.
	files := GtRlNewCommits new filesOfCommit: commit.
	self assert: files size equals: 1.
	self assert: (files first at: 'path') equals: 'a.txt'.
	self assert: (files first at: 'editType') equals: 'edit'.
	self assert: ((files first at: 'patch') beginsWith: '@@').
	self assert: ((files first at: 'patch') includesSubstring: '+new') ]
		ensure: [ directory ensureDeleteAll ].
	^ files
]

{ #category : #examples }
GtRlNewCommitsExamples >> gitDiffFiles [
	<gtExample>
	<return: #Array>
	| newCommits files |
	newCommits := self newCommitsOfRepository.
	newCommits maximumPatchSize.
	files := newCommits
			filesFromGitDiffLines: {'diff --git a/src/A b.st b/src/A b.st'.
					'index 7dcd9ef..91964ec 100644'.
					'--- a/src/A b.st'.
					'+++ b/src/A b.st'.
					'@@ -1,2 +1,2 @@'.
					' same'.
					'-old'.
					'+new'.
					'diff --git a/new.txt b/new.txt'.
					'new file mode 100644'.
					'--- /dev/null'.
					'+++ b/new.txt'.
					'@@ -0,0 +1 @@'.
					'+hello'.
					'diff --git a/gone.txt b/gone.txt'.
					'deleted file mode 100644'.
					'@@ -1 +0,0 @@'.
					'-bye'.
					'diff --git a/old.txt b/moved.txt'.
					'similarity index 100%'.
					'rename from old.txt'.
					'rename to moved.txt'.
					'diff --git a/logo.png b/logo.png'.
					'index 1..2 100644'.
					'Binary files a/logo.png and b/logo.png differ'}.
	self assert: files size equals: 5.
	self
		assert: (files collect: [ :each | each at: 'path' ])
		equals: #('src/A b.st' 'new.txt' 'gone.txt' 'moved.txt' 'logo.png').
	self
		assert: (files collect: [ :each | each at: 'editType' ])
		equals: #('edit' 'add' 'delete' 'rename' 'edit').
	self
		assert: (files first at: 'patch')
		equals: '@@ -1,2 +1,2 @@' , String lf , ' same' , String lf , '-old' , String lf
				, '+new'.
	self assert: ((files at: 4) includesKey: 'patch') not.
	self assert: ((files at: 5) includesKey: 'patch') not.
	self assert: (newCommits filesFromGitDiffLines: #()) isEmpty.
	^ files
]

{ #category : #examples }
GtRlNewCommitsExamples >> newCommitsJson [
	<gtExample>
	<return: #Dictionary>
	| newCommits other json commit expected |
	newCommits := self newCommitsOfRepository.
	other := GtRlNewCommits new
			repository: (self repositoryWithRemote: 'git@github.com:feenkcom/other.git' named: 'other');
			yourself.
	json := NeoJSONReader
			fromString: (GtRlReleaserExportWorkflow new
					newCommitsJsonStringFor: {newCommits.
							other}).
	self assert: (json at: 'version') equals: 1.
	self assert: (json at: 'commits') size equals: 1.
	commit := (json at: 'commits') first.
	expected := newCommits newCommits first.
	self assert: (commit at: 'repository') equals: 'feenkcom/beacon-st'.
	self
		assert: (commit at: 'repositoryUrl')
		equals: 'https://github.com/feenkcom/beacon-st'.
	self assert: (commit at: 'id') equals: expected id asString.
	self
		assert: (commit at: 'url')
		equals: 'https://github.com/feenkcom/beacon-st/commit/' , expected id asString.
	self assert: (commit at: 'author') equals: expected author.
	self assert: (commit at: 'message') equals: expected comment.
	self
		assert: (commit at: 'date') asDateAndTime
		equals: expected datetime asDateAndTime.
	self assert: (commit at: 'files') isEmpty not.
	self assert: ((commit at: 'files') first at: 'path') isString.
	self assert: (((commit at: 'files') first at: 'patch') beginsWith: '@@').
	^ json
]

{ #category : #examples }
GtRlNewCommitsExamples >> newCommitsJsonFile [
	<gtExample>
	<return: #FileReference>
	| directory file workflow json |
	directory := FileSystem memory root.
	workflow := GtRlReleaserExportWorkflow new.
	file := workflow
			printNewCommitsToJsonFile: {self newCommitsOfRepository}
			in: directory.
	self assert: file basename equals: 'newcommits.json'.
	self assert: file exists.
	self
		assert: ((NeoJSONReader fromString: file contents) at: 'commits') size
		equals: 1.
	file := workflow printNewCommitsToJsonFile: #() in: directory.
	json := NeoJSONReader fromString: file contents.
	self assert: (json at: 'commits') isEmpty.
	^ file
]

{ #category : #examples }
GtRlNewCommitsExamples >> newCommitsOfRepository [
	<gtExample>
	<return: #GtRlNewCommits>
	| repository newCommits |
	repository := self
			repositoryWithRemote: 'git@github.com:feenkcom/beacon-st.git'
			named: 'beacon-st'.
	newCommits := GtRlNewCommits new
			repository: repository;
			addCommit: (self stubCommitIn: repository);
			yourself.
	self assert: newCommits webUrl equals: 'https://github.com/feenkcom/beacon-st'.
	self assert: newCommits repositoryName equals: 'feenkcom/beacon-st'.
	self
		assert: (GtRlNewCommits new
				repository: (self repositoryWithRemote: 'https://github.com/feenkcom/Bloc.git' named: 'Bloc');
				webUrl)
		equals: 'https://github.com/feenkcom/Bloc'.
	^ newCommits
]

{ #category : #examples }
GtRlNewCommitsExamples >> newCommitsTextFiles [
	<gtExample>
	<return: #Array>
	| newCommits directory files commit |
	newCommits := self newCommitsOfRepository.
	commit := newCommits newCommits first.
	11 timesRepeat: [ newCommits addCommit: commit ].
	directory := FileSystem memory root.
	files := GtRlReleaserExportWorkflow new
			printNewCommitsToTextFiles: {newCommits}
			in: directory.
	self assert: files size equals: 2.
	self
		assert: (files collect: #basename) asArray
		equals: #('newcommits0.txt' 'newcommits1.txt').
	self
		assert: (files first contents
				beginsWith: 'https://github.com/feenkcom/beacon-st/commit/' , (commit id asString first: 6)
						, ' by ' , commit author , String lf , commit comment).
	self
		assert: (files first contents lines
				select: [ :each | each includesSubstring: '/commit/' ]) size
		equals: 11.
	self
		assert: (files second contents lines
				select: [ :each | each includesSubstring: '/commit/' ]) size
		equals: 1.
	self
		assert: (GtRlReleaserExportWorkflow new printNewCommitsToTextFiles: #() in: directory)
				isEmpty.
	^ files
]

{ #category : #examples }
GtRlNewCommitsExamples >> repositoryWithRemote: aUrl named: aString [
	"A repository without a git process, that only knows its remote and a fixed diff."

	| repository |
	repository := GtRlStubRepository new.
	repository
		name: aString;
		addRemote: (IceGitRemote name: 'origin' url: aUrl);
		diffLines: {'diff --git a/src/A.st b/src/A.st'.
				'index 7dcd9ef..91964ec 100644'.
				'--- a/src/A.st'.
				'+++ b/src/A.st'.
				'@@ -1,2 +1,2 @@'.
				' same'.
				'-old'.
				'+new'}.
	^ repository
]

{ #category : #examples }
GtRlNewCommitsExamples >> stubCommitIn: aRepository [
	"A commit that does not need a git repository."

	^ GtRlStubCommit new
		id: '265f3d0000000000000000000000000000000000';
		author: 'Jane Doe';
		comment: 'Update repository URL' , String lf , 'More details';
		datetime: (DateAndTime
				year: 2026
				month: 11
				day: 30
				hour: 11
				minute: 56
				second: 18
				offset: -3 hours);
		repository: aRepository;
		yourself
]

{ #category : #examples }
GtRlNewCommitsExamples >> truncatedPatch [
	<gtExample>
	<return: #Dictionary>
	| newCommits file |
	newCommits := self newCommitsOfRepository.
	file := (newCommits
			filesFromGitDiffLines: {'diff --git a/big b/big'.
					'@@ -0,0 +1 @@'.
					'+' , (String new: newCommits maximumPatchSize withAll: $x)}) first.
	self assert: (file at: 'patch') size equals: newCommits maximumPatchSize.
	self assert: (file at: 'patchTruncated').
	^ file
]
