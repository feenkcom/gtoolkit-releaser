"
I hold the attributes of one remote runner worker, shared by all the log references and attempts of the checks that it ran, so that a serialized checks runner stores them once.
My runner supplies the artifacts directory that is used to find my logs when the runner was read from CI artifacts.
"
Class {
	#name : #GtRlCheckWorker,
	#superclass : #Object,
	#instVars : [
		'runner',
		'workerAttributes'
	],
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #'ston-core' }
GtRlCheckWorker class >> stonAllInstVarNames [
	"The runner is linked again by GtRlChecksRunner>>#useArtifactsDirectory:, so that a check result serialized on its own does not include the whole runner."

	^ #(workerAttributes)
]

{ #category : #accessing }
GtRlCheckWorker >> artifactsDirectory [
	^ runner ifNotNil: [ :aRunner | aRunner artifactsDirectory ]
]

{ #category : #accessing }
GtRlCheckWorker >> artifactsFileFor: aPath [
	| directory segments file |
	directory := self artifactsDirectory.
	directory ifNil: [ ^ nil ].
	segments := self pathSegmentsOf: aPath.
	segments ifEmpty: [ ^ nil ].
	file := self workingDirectoryFileFor: segments in: directory.
	(file notNil and: [ file isFile ]) ifTrue: [ ^ file ].
	file := directory / 'workerLogs' / segments last.
	^ file isFile ifTrue: [ file ] ifFalse: [ nil ]
]

{ #category : #'gt - extensions' }
GtRlCheckWorker >> gtWorkerAttributesFor: aView [
	<gtView>
	^ aView forward
		title: 'Worker attributes';
		priority: 10;
		object: [ self workerAttributes ];
		view: #gtItemsFor:
]

{ #category : #accessing }
GtRlCheckWorker >> id [
	^ self workerAttributes at: #id ifAbsent: [ nil ]
]

{ #category : #private }
GtRlCheckWorker >> pathSegmentsOf: aPath [
	aPath ifNil: [ ^ #() ].
	^ ((aPath isString ifTrue: [ aPath ] ifFalse: [ aPath fullName ])
		substrings: '/\') asArray
]

{ #category : #printing }
GtRlCheckWorker >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: (self id ifNil: [ 'unknown' ]);
		nextPut: $)
]

{ #category : #accessing }
GtRlCheckWorker >> runner [
	^ runner
]

{ #category : #accessing }
GtRlCheckWorker >> runner: aChecksRunner [
	runner := aChecksRunner
]

{ #category : #accessing }
GtRlCheckWorker >> workerAttributes [
	^ workerAttributes ifNil: [ workerAttributes := Dictionary new ]
]

{ #category : #accessing }
GtRlCheckWorker >> workerAttributes: aDictionary [
	workerAttributes := aDictionary
]

{ #category : #accessing }
GtRlCheckWorker >> workingDirectory [
	^ self workerAttributes at: #workingDirectory ifAbsent: [ nil ]
]

{ #category : #private }
GtRlCheckWorker >> workingDirectoryFileFor: pathSegments in: aDirectory [
	| base relative |
	base := self pathSegmentsOf: self workingDirectory.
	(base notEmpty
		and: [ pathSegments size > base size and: [ (pathSegments first: base size) = base ] ])
		ifFalse: [ ^ nil ].
	relative := pathSegments allButFirst: base size.
	(relative anySatisfy: [ :each | each = '..' or: [ each = '.' ] ])
		ifTrue: [ ^ nil ].
	^ relative inject: aDirectory into: [ :directory :each | directory / each ]
]
