"
I am a repository that only knows its `location`, like the libgit repositories of a release, which cannot run `git` themselves. I let {{gtClass:GtRlNewCommitsExamples}} show how {{gtClass:GtRlNewCommits}} reads diffs from the git command line in a temporary directory.
"
Class {
	#name : #GtRlLocatedStubRepository,
	#superclass : #GtRlIceMinimalRepository,
	#instVars : [
		'location'
	],
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #accessing }
GtRlLocatedStubRepository >> location [
	^ location
]

{ #category : #accessing }
GtRlLocatedStubRepository >> location: aFileReference [
	location := aFileReference
]
