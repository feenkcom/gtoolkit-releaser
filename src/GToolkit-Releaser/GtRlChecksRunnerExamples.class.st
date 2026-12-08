Class {
	#name : #GtRlChecksRunnerExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-ChecksRunner-Examples'
}

{ #category : #examples }
GtRlChecksRunnerExamples >> stonWithCheckResultsAndStatsSubscriber [
	<gtExample>
	| runner notifications subscriber task announcement firstCheck secondCheck results file restored restoredResults restoredAnnouncement |
	runner := GtRlChecksRunner new.
	notifications := OrderedCollection new.
	subscriber := [ :update | notifications add: update ].
	runner stats weak
		when: GtRlChecksRunnerUpdateAnnouncement
		send: #value:
		to: subscriber.

	task := Object new.
	announcement := GtRrTaskCompletedAnnouncement new
			task: task;
			retryTaskInfo: #retryInfo;
			yourself.
	firstCheck := #ExampleClass -> #firstCheck.
	secondCheck := #ExampleClass -> #secondCheck.
	results := runner instVarNamed: #checkResults.
	results at: firstCheck put: (OrderedCollection with: announcement).
	results at: secondCheck put: (OrderedCollection with: announcement).
	runner addTaskResult: announcement.

	file := FileSystem memory root / 'checks.ston'.
	runner stonToFile: file.
	restored := file readStreamDo: [ :stream | STON fromStream: stream ].

	runner stats notifyUpdate.
	restored stats notifyUpdate.
	self assert: notifications size equals: 1.
	restoredResults := restored instVarNamed: #checkResults.
	self assert: restoredResults size equals: 2.
	restoredAnnouncement := (restored instVarNamed: #taskResults) first.
	self assert: (restoredResults at: firstCheck) first == restoredAnnouncement.
	self assert: (restoredResults at: secondCheck) first == restoredAnnouncement.
	self assert: restoredAnnouncement task class equals: Object.
	self assert: restoredAnnouncement retryTaskInfo equals: #retryInfo.
	^ restored
]

{ #category : #examples }
GtRlChecksRunnerExamples >> stonWithSharedPharoLinkTestCaseResult [
	<gtExample>
	| runner result firstCheck secondCheck results file restored restoredResults restoredResult |
	runner := GtRlChecksRunner new.
	runner workerRunner stopLogging.
	result := PharoLinkTestCasePass new
			resourceReport: GtRrCheckResourcesReport new;
			yourself.
	firstCheck := #ExampleClass -> #firstCheck.
	secondCheck := #ExampleClass -> #secondCheck.
	results := runner instVarNamed: #checkResults.
	results at: firstCheck put: (OrderedCollection with: result).
	results at: secondCheck put: (OrderedCollection with: result).

	file := FileSystem memory root / 'checks.ston'.
	runner stonToFile: file.
	restored := file readStreamDo: [ :stream | STON fromStream: stream ].

	restoredResults := restored instVarNamed: #checkResults.
	restoredResult := (restoredResults at: firstCheck) first.
	self assert: restoredResult class equals: PharoLinkTestCasePass.
	self
		assert: restoredResult resourceReport class
		equals: GtRrCheckResourcesReport.
	self assert: (restoredResults at: secondCheck) first == restoredResult.
	^ restored
]

{ #category : #examples }
GtRlChecksRunnerExamples >> stonWithStoppedRemoteRunners [
	<gtExample>
	| runner workerRunner inImageRunner workerManager runtimeSlots originalValues file restored |
	runner := GtRlChecksRunner new.
	workerRunner := runner workerRunner.
	inImageRunner := GtRemoteRunner new
			port: #none;
			yourself.
	runner instVarNamed: #inImageRunner put: inImageRunner.
	runner instVarNamed: #times put: GtRrCheckSchedulingTimes new.
	runner instVarNamed: #initialisationProcess put: [  ] newProcess.
	(runner instVarNamed: #jobs)
		add: (GtRrChecksJob new
				name: 'Initial Job';
				yourself).
	runner stats state: #finished.
	workerManager := workerRunner managerStartupAndShutdown workerManager.
	workerManager instVarNamed: #currentSession put: Smalltalk session.

	[ inImageRunner start.
	inImageRunner managerStartupAndShutdown startInImageWorker ]
		ensure: [ inImageRunner stop ].
	inImageRunner startLogging.
	[ runtimeSlots := {runner -> #(sharedAccess times initialisationProcess).
			workerRunner -> #(sharedAccess log announcer).
			inImageRunner -> #(sharedAccess log announcer).
			workerManager
				-> #(announcementMutex currentSession processes watchdogSemaphore).
			inImageRunner managerStartupAndShutdown -> #(inImageWorker)}.
	originalValues := runtimeSlots
			collect: [ :entry | entry value collect: [ :slot | entry key instVarNamed: slot ] ].

	file := FileSystem memory root / 'checks.ston'.
	runner stonToFile: file.
	runtimeSlots
		with: originalValues
		do: [ :entry :values | 
			| lines |
			lines := (String
					streamContents: [ :stream | 
						(GtRlChecksRunnerStonWriter on: stream)
							prettyPrint: true;
							nextPut: entry key ]) lines.
			entry value
				with: values
				do: [ :slot :value | 
					self assert: value isNotNil description: 'Missing fixture value for ' , slot.
					self assert: (entry key instVarNamed: slot) == value.
					self
						assert: (lines noneSatisfy: [ :line | line beginsWith: String tab , '#' , slot , ' :' ])
						description: 'Export contains ' , slot ] ] ]
		ensure: [ inImageRunner stopLogging.
			workerRunner stopLogging ].

	restored := file readStreamDo: [ :stream | STON fromStream: stream ].
	self assert: restored stats state equals: #finished.
	self assert: restored initialJob name equals: 'Initial Job'.
	self assert: (restored stats instVarNamed: #rlRunner) == restored.
	self
		assert: (restored workerRunner managerStartupAndShutdown workerManager
				instVarNamed: #remoteRunner) == restored workerRunner.
	self assert: (restored instVarNamed: #inImageRunner) port equals: #none.
	^ restored
]

{ #category : #examples }
GtRlChecksRunnerExamples >> stonWithUninitializedRemoteRunners [
	<gtExample>
	| runner file restored |
	runner := GtRlChecksRunner new.
	file := FileSystem memory root / 'checks.ston'.
	runner stonToFile: file.

	restored := file readStreamDo: [ :stream | STON fromStream: stream ].
	self assert: (restored instVarNamed: #workerRunner) isNil.
	self assert: (restored instVarNamed: #inImageRunner) isNil.
	self assert: (restored stats instVarNamed: #rlRunner) == restored.
	^ restored
]
