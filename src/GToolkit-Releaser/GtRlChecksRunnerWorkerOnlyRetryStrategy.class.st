Class {
	#name : #GtRlChecksRunnerWorkerOnlyRetryStrategy,
	#superclass : #GtRlChecksRunnerRetryStrategy,
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #'event handling' }
GtRlChecksRunnerWorkerOnlyRetryStrategy >> inImageTaskCompleted: aTaskFinishedAnnouncement [

	self error: 'Unexpected event... checks should not be run in-image'.
]

{ #category : #'event handling' }
GtRlChecksRunnerWorkerOnlyRetryStrategy >> initialJobTaskCompleted: aTaskCompletedAnnouncement [
	| results stats |
	results := self finalWorkerResultsFor: aTaskCompletedAnnouncement.
	stats := rlRunner stats.
	rlRunner
		critical: [ rlRunner storeTaskResults: aTaskCompletedAnnouncement.
			(aTaskCompletedAnnouncement taskResult ifNil: [ #() ])
				do: [ :result | rlRunner storeCheckFailure: result ].
			stats
				updateWorkerResults: results;
				updateFinalResults: results ].
	stats notifyUpdate
]

{ #category : #'event handling' }
GtRlChecksRunnerWorkerOnlyRetryStrategy >> uiProcessTaskCompleted: aTaskFinishedAnnouncement [

	self error: 'Unexpected event... checks should not be run in-image'.
]
