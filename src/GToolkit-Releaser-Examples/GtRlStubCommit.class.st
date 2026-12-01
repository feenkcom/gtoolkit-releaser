"
I am a commit of {{gtClass:GtRlStubRepository}} that only knows what {{gtClass:GtRlNewCommits}} reads: id, author, comment, datetime and repository. I let {{gtClass:GtRlNewCommitsExamples}} run without any git repository, which is not present in release builds that run the examples.
"
Class {
	#name : #GtRlStubCommit,
	#superclass : #Object,
	#instVars : [
		'id',
		'author',
		'comment',
		'datetime',
		'repository'
	],
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #accessing }
GtRlStubCommit >> author [
	^ author
]

{ #category : #accessing }
GtRlStubCommit >> author: aString [
	author := aString
]

{ #category : #accessing }
GtRlStubCommit >> comment [
	^ comment
]

{ #category : #accessing }
GtRlStubCommit >> comment: aString [
	comment := aString
]

{ #category : #accessing }
GtRlStubCommit >> datetime [
	^ datetime
]

{ #category : #accessing }
GtRlStubCommit >> datetime: aDateAndTime [
	datetime := aDateAndTime
]

{ #category : #accessing }
GtRlStubCommit >> id [
	^ id
]

{ #category : #accessing }
GtRlStubCommit >> id: aString [
	id := aString
]

{ #category : #accessing }
GtRlStubCommit >> repository [
	^ repository
]

{ #category : #accessing }
GtRlStubCommit >> repository: aRepository [
	repository := aRepository
]
