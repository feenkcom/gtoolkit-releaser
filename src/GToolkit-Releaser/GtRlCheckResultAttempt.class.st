Class {
	#name : #GtRlCheckResultAttempt,
	#superclass : #Object,
	#instVars : [
		'announcement',
		'taskId',
		'workerAttributes',
		'logs'
	],
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #accessing }
GtRlCheckResultAttempt >> announcement [
	^ announcement
]

{ #category : #accessing }
GtRlCheckResultAttempt >> announcement: anObject [
	announcement := anObject
]

{ #category : #'gt - views' }
GtRlCheckResultAttempt >> gtWorkerAttributesFor: aView [
	<gtView>
	^ aView forward
		title: 'Worker attributes';
		priority: 10;
		question: 'What worker attributes were captured for this attempt?';
		object: [ workerAttributes ];
		view: #gtItemsFor:
]

{ #category : #initialization }
GtRlCheckResultAttempt >> initialize [
	super initialize.
	workerAttributes := Dictionary new.
	logs := #()
]

{ #category : #accessing }
GtRlCheckResultAttempt >> logs [
	^ logs
]

{ #category : #accessing }
GtRlCheckResultAttempt >> logs: anObject [
	logs := anObject
]

{ #category : #printing }
GtRlCheckResultAttempt >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: (workerAttributes at: #id ifAbsent: [ 'in image / unknown' ]);
		nextPut: $)
]

{ #category : #accessing }
GtRlCheckResultAttempt >> taskId [
	^ taskId
]

{ #category : #accessing }
GtRlCheckResultAttempt >> taskId: anObject [
	taskId := anObject
]

{ #category : #accessing }
GtRlCheckResultAttempt >> workerAttributes [
	^ workerAttributes
]

{ #category : #accessing }
GtRlCheckResultAttempt >> workerAttributes: anObject [
	workerAttributes := anObject
]
