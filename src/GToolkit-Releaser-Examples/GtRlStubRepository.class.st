"
I am a repository that answers a fixed git diff for `git show`, instead of running a git process. I let {{gtClass:GtRlNewCommitsExamples}} produce commit files without any git repository, which is not present in release builds that run the examples.
"
Class {
	#name : #GtRlStubRepository,
	#superclass : #GtRlIceMinimalRepository,
	#instVars : [
		'diffLines'
	],
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #accessing }
GtRlStubRepository >> diffLines: aCollection [
	diffLines := aCollection
]

{ #category : #git }
GtRlStubRepository >> runGitWithArgs: anArray [
	"The answer of `git show --patch`, whatever the arguments."

	^ diffLines ifNil: [ #() ]
]
