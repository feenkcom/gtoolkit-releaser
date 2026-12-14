Class {
	#name : #GtRlCheckResultAttempt,
	#superclass : #Object,
	#instVars : [
		'announcement',
		'taskId',
		'worker',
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
		object: [ self workerAttributes ];
		view: #gtItemsFor:
]

{ #category : #initialization }
GtRlCheckResultAttempt >> initialize [
	super initialize.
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
		print: self workerId;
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
GtRlCheckResultAttempt >> worker [
	^ worker
]

{ #category : #accessing }
GtRlCheckResultAttempt >> worker: aCheckWorker [
	worker := aCheckWorker
]

{ #category : #accessing }
GtRlCheckResultAttempt >> workerAttributes [
	^ worker
		ifNil: [ Dictionary new ]
		ifNotNil: [ :aWorker | aWorker workerAttributes ]
]

{ #category : #accessing }
GtRlCheckResultAttempt >> workerId [
	^ (worker ifNotNil: [ :aWorker | aWorker id ]) ifNil: [ 'in image / unknown' ]
]
