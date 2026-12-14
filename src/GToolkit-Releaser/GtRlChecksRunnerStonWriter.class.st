Class {
	#name : #GtRlChecksRunnerStonWriter,
	#superclass : #STONWriter,
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #private }
GtRlChecksRunnerStonWriter >> excludedSlotsFor: anObject [
	(anObject isKindOf: GtRlChecksRunner)
		ifTrue: [ ^ #(sharedAccess times initialisationProcess workerSources artifactsDirectory) ].
	(anObject isKindOf: GtRemoteRunner) ifTrue: [ ^ #(sharedAccess log announcer) ].
	(anObject isKindOf: GtRrWorkerManager)
		ifTrue: [ ^ #(announcementMutex currentSession processes watchdogSemaphore) ].
	(anObject isKindOf: GtRrManagerStartupAndShutdown)
		ifTrue: [ ^ #(inImageWorker) ].
	(anObject isKindOf: GtRlChecksRunnerStats) ifTrue: [ ^ #(announcer) ].
	^ #()
]

{ #category : #writing }
GtRlChecksRunnerStonWriter >> writeAssociation: anAssociation [
	"Encode associations as objects so they can be read as dictionary keys."

	self writeObject: anAssociation
]

{ #category : #writing }
GtRlChecksRunnerStonWriter >> writeObject: anObject [
	| excludedSlots |
	excludedSlots := self excludedSlotsFor: anObject.
	excludedSlots ifEmpty: [ ^ super writeObject: anObject ].

	self
		writeObject: anObject
		streamMap: [ :map | 
			anObject class stonAllInstVarNames
				do: [ :each | 
					| name value |
					name := each asSymbol.
					(excludedSlots includes: name)
						ifFalse: [ value := anObject instVarNamed: each.
							(value isNotNil or: [ anObject stonShouldWriteNilInstVars ])
								ifTrue: [ map at: name put: value ] ] ] ]
]
