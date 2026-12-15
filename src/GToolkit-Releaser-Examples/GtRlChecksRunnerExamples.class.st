Class {
	#name : #GtRlChecksRunnerExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> artifactsFileFromString [
	<gtExample>
	| directory file restored |
	directory := FileLocator temp
			/ ('GtRlChecksRunnerExamples-' , UUID new asString36).
	[ file := self writeArtifactsOf: self unixCiRunner to: directory.
	restored := GtRlChecksRunner fromArtifactsFile: file fullName.
	self assert: restored artifactsDirectory fullName equals: directory fullName.
	self assert: restored workers size equals: 2.
	self assert: (restored workers allSatisfy: [ :each | each runner == restored ]) ]
		ensure: [ directory ensureDeleteAll ].
	self assert: directory exists not.
	^ restored
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> artifactsLogsWithoutWorkingDirectory [
	<gtExample>
	| directory restored result log |
	directory := FileSystem memory root / 'artifacts'.
	restored := self unixArtifactsRunnerIn: directory.
	restored workers
		do: [ :each | each workerAttributes removeKey: #workingDirectory ].
	result := restored checkResultNamed: (self ciCheckName: #thirdCheck).
	log := result logs detect: [ :each | each kind asString = 'stdouterr' ].
	self assert: log worker workingDirectory isNil.
	self
		assert: log localFile
		equals: directory / 'workerLogs' / 'worker.2253.1.2.stdouterr.log'.
	^ result
]

{ #category : #support }
GtRlChecksRunnerExamples >> ciCheckForSelector: aSelector [
	^ PharoLinkTestCasePass
		className: #GtRlChecksRunnerExamples
		selector: aSelector
		startTimestamp: DateAndTime now
]

{ #category : #support }
GtRlChecksRunnerExamples >> ciCheckName: aSelector [
	^ (self ciCheckForSelector: aSelector) checkName
]

{ #category : #support }
GtRlChecksRunnerExamples >> ciRunnerWithWorkingDirectory: aDirectoryString separator: aSeparatorString [
	| runner |
	runner := GtRlChecksRunner new.
	{#firstCheck -> 'worker.2253.1.1'.
		#secondCheck -> 'worker.2253.1.1'.
		#thirdCheck -> 'worker.2253.1.2'}
		do: [ :each | 
			runner
				storeTaskResults: (self
						ciTaskForSelector: each key
						workerId: each value
						workingDirectory: aDirectoryString
						separator: aSeparatorString) ].
	^ runner
]

{ #category : #support }
GtRlChecksRunnerExamples >> ciTaskForSelector: aSelector workerId: anId workingDirectory: aDirectoryString separator: aSeparatorString [
	| check prefix task |
	check := self ciCheckForSelector: aSelector.
	prefix := aDirectoryString , aSeparatorString , 'workerLogs' , aSeparatorString
			, anId.
	task := GtRrExplicitExampleTask checkNames: {check checkName}.
	task
		result: {check};
		workerAttributes: (Dictionary new
				at: #id put: anId;
				at: #workingDirectory put: aDirectoryString;
				at: #workerIpAddress put: '192.0.2.1';
				at: #workerLogPaths
					put: (Dictionary new
							at: #stdouterr put: prefix , '.stdouterr.log';
							at: #beacon put: prefix , '.beacon.log';
							at: #PharoDebug put: prefix , '.PharoDebug.log';
							yourself);
				yourself).
	^ GtRrTaskCompletedAnnouncement task: task
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> liveRunnerUsesOriginalLogPaths [
	<gtExample>
	| runner worker file log remote |
	runner := self unixCiRunner.
	self assert: runner artifactsDirectory isNil.
	self assert: runner workers size equals: 2.
	remote := (runner checkResultNamed: (self ciCheckName: #firstCheck)) logs.
	self assert: remote size equals: 3.
	self assert: (remote allSatisfy: [ :each | each localFile isNil ]).
	worker := remote first worker.
	file := FileSystem memory root / 'worker.stdouterr.log'.
	file writeStreamDo: [ :stream | stream nextPutAll: 'live output' ].
	log := GtRlCheckLogReference new
			kind: #stdouterr;
			path: file;
			worker: worker;
			local: true;
			yourself.
	self assert: log artifactsDirectory isNil.
	self assert: log localFile equals: file.
	self assert: log localFile contents equals: 'live output'.
	log local: false.
	self assert: log localFile isNil.
	log local: true.
	^ log
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> missingPharoDebugArtifactsLog [
	<gtExample>
	| result log |
	result := (self unixArtifactsRunnerIn: FileSystem memory root / 'artifacts')
			checkResultNamed: (self ciCheckName: #firstCheck).
	log := result logs detect: [ :each | each kind asString = 'PharoDebug' ].
	self assert: log artifactsDirectory notNil.
	self assert: log localFile isNil.
	self assert: result stackTraceEntries isEmpty.
	self assert: result localFiles size equals: 2.
	^ result
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> relocatedArtifactsLogs [
	<gtExample>
	| fileSystem directory moved restored log |
	fileSystem := FileSystem memory.
	directory := fileSystem root / 'artifacts'.
	moved := fileSystem root / 'moved'.
	restored := self unixArtifactsRunnerIn: directory.
	log := (restored checkResultNamed: (self ciCheckName: #firstCheck)) logs
			detect: [ :each | each kind asString = 'stdouterr' ].
	self
		assert: log localFile
		equals: directory / 'workerLogs' / 'worker.2253.1.1.stdouterr.log'.
	self writeWorkerLogsIn: moved.
	(directory / 'workerLogs') deleteAll.
	self assert: log localFile isNil.
	restored useArtifactsDirectory: moved.
	self assert: restored artifactsDirectory equals: moved.
	self
		assert: log localFile
		equals: moved / 'workerLogs' / 'worker.2253.1.1.stdouterr.log'.
	^ restored
]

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

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> stonWithSharedCheckWorkers [
	<gtExample>
	| directory file unlinked restored workers attempts first second |
	directory := FileSystem memory root / 'artifacts'.
	file := self writeArtifactsOf: self unixCiRunner to: directory.
	self
		assert: (file contents allRangesOfSubstring: 'GtRlCheckWorker{') size
		equals: 2.
	unlinked := STON fromString: file contents.
	self assert: unlinked workers size equals: 2.
	self assert: (unlinked workers allSatisfy: [ :each | each runner isNil ]).
	restored := GtRlChecksRunner fromArtifactsFile: file.
	self assert: restored artifactsDirectory equals: directory.
	workers := restored workers.
	self assert: workers size equals: 2.
	self assert: (workers allSatisfy: [ :each | each runner == restored ]).
	attempts := (restored instVarNamed: #checkResults) values
			flatCollect: [ :each | each attempts ].
	self assert: attempts size equals: 3.
	self
		assert: (attempts
				allSatisfy: [ :attempt | 
					(workers identityIncludes: attempt worker)
						and: [ attempt logs size = 3
								and: [ attempt logs allSatisfy: [ :log | log worker == attempt worker ] ] ] ]).
	first := (restored checkResultNamed: (self ciCheckName: #firstCheck)) attempts
			first.
	second := (restored checkResultNamed: (self ciCheckName: #secondCheck))
			attempts first.
	self assert: first worker == second worker.
	self assert: first workerId equals: 'worker.2253.1.1'.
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

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> unixArtifactsLogs [
	<gtExample>
	| directory result log |
	directory := FileSystem memory root / 'artifacts'.
	result := (self unixArtifactsRunnerIn: directory)
			checkResultNamed: (self ciCheckName: #thirdCheck).
	log := result logs detect: [ :each | each kind asString = 'stdouterr' ].
	self assert: log local equals: false.
	self
		assert: log path
		equals: '/home/ubuntu/jenkins/workspace/feenkcom_gtoolkit_main/gt-examples/workerLogs/worker.2253.1.2.stdouterr.log'.
	self
		assert: log localFile
		equals: directory / 'workerLogs' / 'worker.2253.1.2.stdouterr.log'.
	self
		assert: (result stdoutContents includesSubstring: 'worker.2253.1.2 output').
	self assert: result localFiles size equals: 2.
	^ result
]

{ #category : #support }
GtRlChecksRunnerExamples >> unixArtifactsRunnerIn: aDirectory [
	| runner |
	runner := GtRlChecksRunner
			fromArtifactsFile: (self writeArtifactsOf: self unixCiRunner to: aDirectory).
	self writeWorkerLogsIn: aDirectory.
	^ runner
]

{ #category : #support }
GtRlChecksRunnerExamples >> unixCiRunner [
	^ self
		ciRunnerWithWorkingDirectory: '/home/ubuntu/jenkins/workspace/feenkcom_gtoolkit_main/gt-examples'
		separator: '/'
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> windowsArtifactsLogs [
	<gtExample>
	| directory restored result log |
	directory := FileSystem memory root / 'artifacts'.
	restored := GtRlChecksRunner
			fromArtifactsFile: (self writeArtifactsOf: self windowsCiRunner to: directory).
	self writeWorkerLogsIn: directory.
	result := restored checkResultNamed: (self ciCheckName: #firstCheck).
	log := result logs detect: [ :each | each kind asString = 'beacon' ].
	self
		assert: log path
		equals: 'C:\j\workspace\feenkcom_gtoolkit_main\gt-examples\workerLogs\worker.2253.1.1.beacon.log'.
	self
		assert: log localFile
		equals: directory / 'workerLogs' / 'worker.2253.1.1.beacon.log'.
	self
		assert: (result stdoutContents includesSubstring: 'worker.2253.1.1 output').
	^ result
]

{ #category : #support }
GtRlChecksRunnerExamples >> windowsCiRunner [
	^ self
		ciRunnerWithWorkingDirectory: 'C:\j\workspace\feenkcom_gtoolkit_main\gt-examples'
		separator: '\'
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> workersWithoutIdShareAttributes [
	<gtExample>
	| runner shared other tasks directory restored attempts |
	runner := GtRlChecksRunner new.
	shared := Dictionary new
			at: #runInImage put: true;
			at: #workerLogPaths
				put: (Dictionary new
						at: #stdouterr put: '/in-image/stdouterr.log';
						yourself);
			yourself.
	other := shared copy.
	tasks := {#firstCheck -> shared.
			#secondCheck -> shared.
			#thirdCheck -> other}
			collect: [ :each | 
				| check task |
				check := self ciCheckForSelector: each key.
				task := GtRrExplicitExampleTask checkNames: {check checkName}.
				task
					result: {check};
					workerAttributes: each value.
				GtRrTaskCompletedAnnouncement task: task ].
	tasks do: [ :each | runner storeTaskResults: each ].
	self assert: runner workers size equals: 2.
	attempts := #(#firstCheck #secondCheck #thirdCheck)
			collect: [ :each | (runner checkResultNamed: (self ciCheckName: each)) attempts first ].
	self assert: attempts first worker == attempts second worker.
	self assert: attempts first worker ~~ attempts third worker.
	self
		assert: (attempts
				allSatisfy: [ :each | each logs size = 1 and: [ each logs first worker == each worker ] ]).
	self assert: attempts first workerId equals: 'in image / unknown'.
	directory := FileSystem memory root / 'artifacts'.
	restored := GtRlChecksRunner
			fromArtifactsFile: (self writeArtifactsOf: runner to: directory).
	self assert: restored workers size equals: 2.
	self assert: (restored workers allSatisfy: [ :each | each runner == restored ]).
	attempts := #(#firstCheck #secondCheck #thirdCheck)
			collect: [ :each | (restored checkResultNamed: (self ciCheckName: each)) attempts first ].
	self assert: attempts first worker == attempts second worker.
	self assert: attempts first worker ~~ attempts third worker.
	self
		assert: (attempts
				allSatisfy: [ :each | 
					(restored workers identityIncludes: each worker)
						and: [ each logs first worker == each worker ] ]).
	^ restored
]

{ #category : #'examples - artifacts' }
GtRlChecksRunnerExamples >> workingDirectoryArtifactsLog [
	<gtExample>
	| workingDirectory runner task directory restored log file |
	workingDirectory := '/home/ubuntu/jenkins/workspace/feenkcom_gtoolkit_main/gt-examples'.
	runner := GtRlChecksRunner new.
	task := self
			ciTaskForSelector: #firstCheck
			workerId: 'worker.2253.1.1'
			workingDirectory: workingDirectory
			separator: '/'.
	(task executionData workerAttributes at: #workerLogPaths)
		at: #stdouterr
		put: workingDirectory , '/other/worker.2253.1.1.stdouterr.log'.
	runner storeTaskResults: task.
	directory := FileSystem memory root / 'artifacts'.
	restored := GtRlChecksRunner
			fromArtifactsFile: (self writeArtifactsOf: runner to: directory).
	file := directory / 'other' / 'worker.2253.1.1.stdouterr.log'.
	file parent ensureCreateDirectory.
	file writeStreamDo: [ :stream | stream nextPutAll: 'other output' ].
	log := (restored checkResultNamed: (self ciCheckName: #firstCheck)) logs
			detect: [ :each | each kind asString = 'stdouterr' ].
	self assert: (directory / 'workerLogs' / file basename) exists not.
	self assert: log localFile equals: file.
	self assert: log localFile contents equals: 'other output'.
	^ log
]

{ #category : #support }
GtRlChecksRunnerExamples >> writeArtifactsOf: aRunner to: aDirectory [
	| file |
	aDirectory ensureCreateDirectory.
	file := aDirectory / 'checks.ston'.
	aRunner stonToFile: file.
	^ file
]

{ #category : #support }
GtRlChecksRunnerExamples >> writeWorkerLogsIn: aDirectory [
	| logs |
	logs := aDirectory / 'workerLogs'.
	logs ensureCreateDirectory.
	#('worker.2253.1.1' 'worker.2253.1.2')
		do: [ :each | 
			logs / (each , '.stdouterr.log')
				writeStreamDo: [ :stream | stream nextPutAll: each , ' output' ].
			(logs / (each , '.beacon.log')) ensureCreateFile ]
]
