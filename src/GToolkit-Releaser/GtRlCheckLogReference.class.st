Class {
	#name : #GtRlCheckLogReference,
	#superclass : #Object,
	#instVars : [
		'kind',
		'path',
		'worker',
		'local'
	],
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #accessing }
GtRlCheckLogReference >> artifactsDirectory [
	^ worker ifNotNil: [ :aWorker | aWorker artifactsDirectory ]
]

{ #category : #'gt - views' }
GtRlCheckLogReference >> gtLocalFileFor: aView [
	<gtView>
	self localFile ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Local file';
		priority: 10;
		question: 'What is in this locally accessible log?';
		object: [ self inspectionTarget ];
		view: (kind asString = 'beacon'
				ifTrue: [ #gtSignalsFor: ]
				ifFalse: [ #gtContentsFor: ])
]

{ #category : #accessing }
GtRlCheckLogReference >> inspectionTarget [
	| file |
	file := self localFile.
	file ifNil: [ ^ self ].
	^ kind asString = 'beacon'
		ifTrue: [ GtBeaconJsonLogReader new filename: file ]
		ifFalse: [ file ]
]

{ #category : #accessing }
GtRlCheckLogReference >> kind [
	^ kind
]

{ #category : #accessing }
GtRlCheckLogReference >> kind: anObject [
	kind := anObject
]

{ #category : #accessing }
GtRlCheckLogReference >> local [
	^ local
]

{ #category : #accessing }
GtRlCheckLogReference >> local: anObject [
	local := anObject
]

{ #category : #accessing }
GtRlCheckLogReference >> localFile [
	self artifactsDirectory ifNotNil: [ ^ worker artifactsFileFor: path ].
	^ local = true
		ifTrue: [ | file |
			file := path asFileReference.
			file isFile ifTrue: [ file ] ifFalse: [ nil ] ]
		ifFalse: [ nil ]
]

{ #category : #accessing }
GtRlCheckLogReference >> path [
	^ path
]

{ #category : #accessing }
GtRlCheckLogReference >> path: anObject [
	path := anObject
]

{ #category : #printing }
GtRlCheckLogReference >> printOn: aStream [
	aStream
		print: kind;
		nextPutAll: ': ';
		nextPutAll: path asString
]

{ #category : #accessing }
GtRlCheckLogReference >> worker [
	^ worker
]

{ #category : #accessing }
GtRlCheckLogReference >> worker: aCheckWorker [
	worker := aCheckWorker
]

{ #category : #accessing }
GtRlCheckLogReference >> workerAttributes [
	^ worker
		ifNil: [ Dictionary new ]
		ifNotNil: [ :aWorker | aWorker workerAttributes ]
]
