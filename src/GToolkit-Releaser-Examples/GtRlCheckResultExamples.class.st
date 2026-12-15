Class {
	#name : #GtRlCheckResultExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples-Examples'
}

{ #category : #examples }
GtRlCheckResultExamples >> aggregateLogViewNavigation [
	<gtExample>
	| result signals traces signalEntry traceEntry |
	result := self logsFromMultipleAttempts.
	signals := result gtSignalsFor: GtPhlowView new.
	traces := result gtStackTracesFor: GtPhlowView new.
	signalEntry := signals itemsProviderComputation value last.
	traceEntry := traces itemsProviderComputation value last.
	self assert: signalEntry key first == result attempts last.
	self assert: traceEntry key first == result attempts last.
	self
		assert: (signals transformation transformedValueFrom: signalEntry selection: #(2))
				== signalEntry value.
	self
		assert: (traces transformation transformedValueFrom: traceEntry selection: #(2))
				== traceEntry value.
	self
		assert: traceEntry value logInspector class
		equals: GtPharoDebugLogInspector.
	self assert: traceEntry value description equals: 'Example error'.
	self assert: traceEntry value frames notEmpty.
	^ result
]

{ #category : #private }
GtRlCheckResultExamples >> assertFailureAndErrorNavigationIn: runner [
	{#gtFailuresFor:.
		#gtErrorsFor:}
		do: [ :selector | 
			| view announcement target |
			view := runner perform: selector with: GtPhlowView new.
			announcement := view itemsProviderComputation value first.
			target := view transformation
					transformedValueFrom: announcement
					selection: #(1).
			self assert: target class equals: GtRlCheckResult.
			self assert: target == (runner checkResultNamed: announcement checkName).
			self assert: target announcements size equals: 2.
			self assert: target announcements last == announcement.
			self
				assert: (target attempts first workerAttributes at: #id)
				equals: 'first-worker'.
			self
				assert: (target attempts last workerAttributes at: #id)
				equals: 'retry-worker'.
			self assert: target attempts first taskId ~= target attempts last taskId ]
]

{ #category : #examples }
GtRlCheckResultExamples >> attemptWithoutWorker [
	<gtExample>
	| runner check result |
	runner := GtRlChecksRunner new.
	check := self checkAnnouncement.
	runner storeCheckResult: check.
	result := runner checkResultNamed: check checkName.
	self assert: result announcements first == check.
	self assert: result attempts first workerAttributes isEmpty.
	self assert: result logs isEmpty.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> beaconLogNavigation [
	<gtExample>
	| file beacon stdout reader result |
	file := FileSystem memory root / 'worker.beacon.log'.
	file ensureCreateFile.
	beacon := GtRlCheckLogReference new
			kind: 'beacon';
			path: file;
			local: true;
			yourself.
	stdout := GtRlCheckLogReference new
			kind: #stdouterr;
			path: file;
			local: true;
			yourself.
	reader := beacon inspectionTarget.
	self assert: reader class equals: GtBeaconJsonLogReader.
	self assert: reader filename equals: file.
	self assert: reader signals isEmpty.
	self assert: stdout inspectionTarget equals: file.
	result := self emptyResult.
	result
		addAnnouncement: self checkAnnouncement
		task: nil
		worker: nil
		logs: {beacon.
				stdout}.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> beaconLogViewNavigation [
	<gtExample>
	| result beacon logsView filesView logsTarget filesTarget |
	result := self beaconLogNavigation.
	beacon := result logs first.
	logsView := result gtLogsFor: GtPhlowView new.
	filesView := result gtLocalFilesFor: GtPhlowView new.
	logsTarget := logsView transformation
			transformedValueFrom: beacon
			selection: #(1).
	filesTarget := filesView transformation
			transformedValueFrom: beacon
			selection: #(1).
	self assert: logsTarget class equals: GtBeaconJsonLogReader.
	self assert: filesTarget class equals: GtBeaconJsonLogReader.
	self assert: logsTarget filename equals: beacon localFile.
	self assert: filesTarget filename equals: beacon localFile.
	self
		assert: (logsView transformation transformedValueFrom: result logs last selection: #(2))
		equals: result logs last localFile.
	self
		assert: (beacon gtLocalFileFor: GtPhlowView new) object value class
		equals: GtBeaconJsonLogReader.
	self
		assert: (beacon gtLocalFileFor: GtPhlowView new) viewSymbol
		equals: #gtSignalsFor:.
	^ filesTarget
]

{ #category : #private }
GtRlCheckResultExamples >> checkAnnouncement [
	^ PharoLinkTestCasePass
		className: #GtRlCheckResultExamples
		selector: #emptyResult
		startTimestamp: DateAndTime now
]

{ #category : #examples }
GtRlCheckResultExamples >> ciResultsKeepFinalAnnouncement [
	<gtExample>
	| runner first second firstTask secondTask result |
	runner := GtRlChecksRunner new.
	first := self checkAnnouncement.
	second := self checkAnnouncement.
	firstTask := self taskWithWorker: 'first-worker' result: first.
	secondTask := self taskWithWorker: 'second-worker' result: second.
	(runner instVarNamed: #jobs) add: (GtRrChecksJob tasks: {firstTask task}).
	runner
		storeTaskResults: firstTask;
		storeTaskResults: secondTask.
	self assert: runner ciResults first value == second.
	result := runner resultsForClassNames: {first checkName key}.
	self assert: result first class equals: GtRlCheckResult.
	self assert: result first announcements size equals: 2.
	^ runner
]

{ #category : #examples }
GtRlCheckResultExamples >> emptyPharoDebugLog [
	<gtExample>
	| result |
	result := self emptyResult.
	result
		addAnnouncement: self checkAnnouncement
		task: nil
		worker: nil
		logs: {self localLogKind: #PharoDebug contents: ''}.
	self assert: result stackTraceEntries isEmpty.
	self
		assert: (result gtStackTracesFor: GtPhlowView new) itemsProviderComputation value
				isEmpty.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> emptyResult [
	<gtExample>
	| result |
	result := GtRlCheckResult new
			checkName: self checkAnnouncement checkName;
			yourself.
	self assert: result announcements isEmpty.
	self assert: result attempts isEmpty.
	self assert: result localFiles isEmpty.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> emptyTestCaseView [
	<gtExample>
	| result view |
	result := self emptyResult.
	view := result gtTestCaseFor: GtPhlowView new.
	self assert: view class equals: GtPhlowEmptyView.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> equalWorkerLogFileReferences [
	<gtExample>
	| result firstFile secondFile |
	result := self sharedWorkerLogFiles.
	result attempts last logs
		do: [ :log | log path: log localFile parent / log localFile basename ].
	firstFile := result attempts first logs first localFile.
	secondFile := result attempts last logs first localFile.
	self assert: firstFile = secondFile.
	self assert: firstFile ~~ secondFile.
	self assert: (result localLogFilesOfKind: #stdouterr) size equals: 1.
	self assert: result signalEntries size equals: 1.
	self assert: result stackTraceEntries size equals: 1.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> failureAndErrorViewNavigation [
	<gtExample>
	| runner |
	runner := self runnerWithFailureAndErrorHistory.
	self assertFailureAndErrorNavigationIn: runner.
	^ runner
]

{ #category : #examples }
GtRlCheckResultExamples >> legacyFailureAndErrorViewNavigation [
	<gtExample>
	| runner results previous |
	runner := self runnerWithFailureAndErrorHistory.
	results := runner instVarNamed: #checkResults.
	previous := results collect: [ :result | result announcements ].
	previous
		keysAndValuesDo: [ :name :announcements | results at: name put: announcements ].
	self assertFailureAndErrorNavigationIn: runner.
	previous
		keysAndValuesDo: [ :name :announcements | 
			self
				assert: (runner checkResultNamed: name) announcements asArray
				equals: announcements asArray ].
	^ runner
]

{ #category : #examples }
GtRlCheckResultExamples >> legacyLogsInDifferentWorkerDirectory [
	<gtExample>
	| runner remote startup manager task check directory logs byKind |
	runner := GtRlChecksRunner new.
	remote := GtRemoteRunner new.
	startup := GtRrLocalManagerStartupAndShutdown new.
	remote managerStartupAndShutdown: startup.
	manager := startup workerManager.
	directory := FileLocator temp / 'GtRlCheckResultExamplesWorker'.
	manager settings workingDirectory: directory.
	manager instVarNamed: #logPrefix put: 'worker.example.1'.
	runner instVarNamed: #workerRunner put: remote.
	check := self checkAnnouncement.
	task := self taskWithWorker: 'local-worker' result: check.
	task executionData workerAttributes
		removeKey: #workerLogPaths;
		at: #workingDirectory put: directory fullName;
		at: #gtRrWorkerIndex put: '7'.
	logs := runner logReferencesForTask: task.
	byKind := Dictionary new.
	logs do: [ :log | byKind at: log kind put: log ].
	self
		assert: (byKind at: #beacon) path
		equals: (directory / 'workerLogs' / 'worker.example.1.7.beacon.log') fullName.
	self
		assert: (byKind at: #PharoDebug) path
		equals: (directory / 'workerLogs' / 'worker.example.1.7.PharoDebug.log') fullName.
	self
		assert: (byKind at: #stdouterr) path
		equals: (manager logFileForIndex: '7') fullName.
	self
		assert: (byKind at: #beacon) path asFileReference parent
				~= (byKind at: #stdouterr) path asFileReference parent.
	^ logs
]

{ #category : #examples }
GtRlCheckResultExamples >> legacyResults [
	<gtExample>
	| runner check task result legacy |
	runner := GtRlChecksRunner new.
	check := self checkAnnouncement.
	task := self taskWithWorker: 'legacy-worker' result: check.
	legacy := OrderedCollection with: check.
	(runner instVarNamed: #checkResults) at: check checkName put: legacy.
	runner addTaskResult: task.
	result := runner checkResultNamed: check checkName.
	self assert: result announcements first == check.
	self
		assert: (result attempts first workerAttributes at: #id)
		equals: 'legacy-worker'.
	self assert: legacy size equals: 1.
	self assert: (runner checkResultNamed: check checkName) == result.
	^ runner
]

{ #category : #private }
GtRlCheckResultExamples >> localLogKind: aKind contents: aString [
	| file |
	file := FileSystem memory root / ('worker.' , aKind asString , '.log').
	file writeStreamDo: [ :stream | stream nextPutAll: aString ].
	^ GtRlCheckLogReference new
		kind: aKind;
		path: file;
		local: true;
		yourself
]

{ #category : #examples }
GtRlCheckResultExamples >> localLogReference [
	<gtExample>
	| log file |
	file := FileSystem memory root / 'worker.stdouterr.log'.
	file writeStreamDo: [ :stream | stream nextPutAll: 'example log' ].
	log := GtRlCheckLogReference new
			kind: #stdouterr;
			path: file;
			local: true;
			yourself.
	self assert: log localFile contents equals: 'example log'.
	self assert: log workerAttributes isEmpty.
	^ log
]

{ #category : #examples }
GtRlCheckResultExamples >> loggerStartupCapturesPaths [
	<gtExample>
	| worker directory arguments previousLog paths previousLogger |
	worker := GtRlCheckResultLoggingWorker new.
	directory := FileSystem memory root / 'logs'.
	directory ensureCreateDirectory.
	arguments := Dictionary new
			at: #log put: true;
			at: #logDir
				put: (Dictionary new
						at: #directory put: #directory -> directory;
						yourself);
			at: #logPrefix
				put: (Dictionary new
						at: #prefix put: #prefix -> 'example-worker';
						yourself);
			yourself.
	worker attributes at: #workerStdouterrLog put: '/parent/stdouterr.log'.
	previousLog := Smalltalk logFileName.
	previousLogger := MemoryLogger instance.
	[ worker startLoggerFor: worker arguments: arguments.
	paths := worker attributes at: #workerLogPaths.
	self
		assert: (paths at: #beacon)
		equals: (directory / 'example-worker.beacon.log') fullName.
	self assert: (paths at: #PharoDebug) equals: Smalltalk logFileName.
	self assert: (paths at: #stdouterr) equals: '/parent/stdouterr.log'.
	self assert: MemoryLogger instance == previousLogger ]
		ensure: [ worker stopExampleLogger.
			Smalltalk logFileName: previousLog ].
	self assert: Smalltalk logFileName equals: previousLog.
	^ worker
]

{ #category : #examples }
GtRlCheckResultExamples >> logsFromMultipleAttempts [
	<gtExample>
	| result beacon debug first second |
	result := self emptyResult.
	beacon := GtBeaconJsonSignalSerializer new
			serializeSignal: (StringSignal new
					message: 'example signal';
					yourself)
			logger: nil.
	debug := String cr
			join: #('THERE_BE_DRAGONS_HERE' 'Example error' '2026-12-11T12:00:00Z' 'Pharo Image: example.image' '' 'Object>>example' '' '' 'Object>>second' '' 'end trace' '').
	first := result
			addAnnouncement: self checkAnnouncement
			task: nil
			worker: nil
			logs: {self localLogKind: #stdouterr contents: 'first output'.
					self localLogKind: #beacon contents: beacon.
					self localLogKind: #PharoDebug contents: debug}.
	first taskId: 'first-task'.
	second := result
			addAnnouncement: self checkAnnouncement
			task: nil
			worker: nil
			logs: {self localLogKind: #stdouterr contents: 'retry output'.
					self localLogKind: #beacon contents: beacon.
					self localLogKind: #PharoDebug contents: debug}.
	second taskId: 'retry-task'.
	self assert: (result stdoutContents includesSubstring: 'first output').
	self assert: (result stdoutContents includesSubstring: 'retry output').
	self assert: (result stdoutContents includesSubstring: 'Attempt 1 / task').
	self assert: (result stdoutContents includesSubstring: 'Attempt 2 / task').
	self assert: result signalEntries size equals: 2.
	self assert: result signalEntries first key first == first.
	self assert: result signalEntries last key first == second.
	self assert: result stackTraceEntries size equals: 2.
	self assert: result stackTraceEntries first key first == first.
	self assert: result stackTraceEntries last key first == second.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> missingLogViews [
	<gtExample>
	| result |
	result := self emptyResult.
	self
		assert: (result gtStdoutFor: GtPhlowView new) class
		equals: GtPhlowEmptyView.
	self
		assert: (result gtSignalsFor: GtPhlowView new) class
		equals: GtPhlowEmptyView.
	self
		assert: (result gtStackTracesFor: GtPhlowView new) class
		equals: GtPhlowEmptyView.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> runnerWithFailureAndErrorHistory [
	<gtExample>
	| runner |
	runner := GtRlChecksRunner new.
	{PharoLinkTestCaseFailure -> #emptyResult.
		PharoLinkTestCaseError -> #workerAttempts}
		do: [ :entry | 
			#('first-worker' 'retry-worker')
				do: [ :worker | 
					| check |
					check := entry key
							className: #GtRlCheckResultExamples
							selector: entry value
							startTimestamp: DateAndTime now.
					check
						initializeExceptionClass: Error
						messageText: 'example problem'
						trace: ''.
					runner
						storeTaskResults: (self taskWithWorker: worker result: check);
						storeCheckFailure: check ] ].
	self assert: runner failureResults size equals: 1.
	self assert: runner errorResults size equals: 1.
	^ runner
]

{ #category : #examples }
GtRlCheckResultExamples >> samePathOnDistinctFileSystems [
	<gtExample>
	| result firstFile secondFile |
	result := self logsFromMultipleAttempts.
	firstFile := result attempts first logs first localFile.
	secondFile := result attempts last logs first localFile.
	self assert: firstFile fullName equals: secondFile fullName.
	self assert: firstFile ~= secondFile.
	self assert: (result localLogFilesOfKind: #stdouterr) size equals: 2.
	self assert: result signalEntries size equals: 2.
	self assert: result stackTraceEntries size equals: 2.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> sharedWorkerLogFiles [
	<gtExample>
	| result first second signals traces signalEntry traceEntry |
	result := self logsFromMultipleAttempts.
	first := result attempts first.
	second := result attempts last.
	second
		logs: (first logs
				collect: [ :log | 
					GtRlCheckLogReference new
						kind: log kind;
						path: log localFile;
						worker: log worker;
						local: true;
						yourself ]).
	self assert: first logs first localFile == second logs first localFile.
	self assert: (result localLogFilesOfKind: #stdouterr) size equals: 1.
	self
		assert: result stdoutContents
		equals: (result labelsForAttempts: result attempts) , String cr , 'first output'
				, String cr , String cr.
	signals := result gtSignalsFor: GtPhlowView new.
	traces := result gtStackTracesFor: GtPhlowView new.
	self assert: signals itemsProviderComputation value size equals: 1.
	self assert: traces itemsProviderComputation value size equals: 1.
	signalEntry := signals itemsProviderComputation value first.
	traceEntry := traces itemsProviderComputation value first.
	self assert: signalEntry key asArray equals: result attempts asArray.
	self assert: traceEntry key asArray equals: result attempts asArray.
	self
		assert: (signals transformation transformedValueFrom: signalEntry selection: #(1))
				== signalEntry value.
	self
		assert: (traces transformation transformedValueFrom: traceEntry selection: #(1))
				== traceEntry value.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> stonRoundTrip [
	<gtExample>
	| original string restored |
	original := self workerAttempts.
	self assert: original attempts last worker runner notNil.
	string := STON toString: original.
	self assert: (string includesSubstring: 'GtRlChecksRunner') not.
	restored := STON fromString: string.
	self assert: restored checkName equals: original checkName.
	self assert: restored announcements size equals: 2.
	self assert: restored attempts last workerId equals: 'second-worker'.
	self assert: restored attempts last worker runner isNil.
	self
		assert: restored attempts last logs first worker == restored attempts last worker.
	self assert: restored logs size equals: 2.
	^ restored
]

{ #category : #private }
GtRlCheckResultExamples >> taskWithWorker: workerId result: check [
	| task |
	task := GtRrExplicitExampleTask checkNames: {check checkName}.
	task
		result: {check};
		workerAttributes: (GtStringContentDictionary new
				at: #id put: workerId;
				at: #workerIpAddress put: '192.0.2.1';
				at: #workerLogPaths
					put: (Dictionary new
							at: #beacon put: '/remote/worker.beacon.log';
							yourself);
				yourself).
	^ GtRrTaskCompletedAnnouncement task: task
]

{ #category : #examples }
GtRlCheckResultExamples >> testCaseViewNavigation [
	<gtExample>
	| result view announcementView sourceView |
	result := self workerAttempts.
	view := result gtTestCaseFor: GtPhlowView new.
	self assert: view title equals: 'Test case'.
	self assert: view object value == result announcements first.
	self assert: view viewSymbol equals: #gtTestCaseFor:.
	announcementView := view object value gtTestCaseFor: GtPhlowView new.
	self assert: announcementView object value == (self class >> #emptyResult).
	self assert: announcementView viewSymbol equals: #gtSourceFor:.
	sourceView := view computeForwardedView.
	self assert: sourceView class equals: GtPhlowExplicitView.
	self assert: sourceView title equals: 'Source'.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> unavailableLogViews [
	<gtExample>
	| result log |
	result := self emptyResult.
	log := self localLogKind: #stdouterr contents: 'remote output'.
	log local: false.
	result
		addAnnouncement: self checkAnnouncement
		task: nil
		worker: nil
		logs: {log}.
	self
		assert: (result gtStdoutFor: GtPhlowView new) class
		equals: GtPhlowEmptyView.
	self assert: result stdoutContents isEmpty.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> workerAttempts [
	<gtExample>
	| runner first second result firstTask secondTask |
	runner := GtRlChecksRunner new.
	first := self checkAnnouncement.
	second := self checkAnnouncement.
	firstTask := self taskWithWorker: 'first-worker' result: first.
	secondTask := self taskWithWorker: 'second-worker' result: second.
	runner
		storeTaskResults: firstTask;
		storeTaskResults: secondTask.
	result := runner checkResultNamed: first checkName.
	self
		assert: result announcements asArray
		equals: {first.
				second}.
	self
		assert: (result attempts first workerAttributes at: #id)
		equals: 'first-worker'.
	self
		assert: (result attempts last workerAttributes at: #id)
		equals: 'second-worker'.
	self assert: result attempts first taskId equals: firstTask taskId.
	self assert: result logs size equals: 2.
	self assert: result localFiles isEmpty.
	^ result
]

{ #category : #examples }
GtRlCheckResultExamples >> workerAttributeSnapshot [
	<gtExample>
	| runner check task result |
	runner := GtRlChecksRunner new.
	check := self checkAnnouncement.
	task := self taskWithWorker: 'original-worker' result: check.
	runner storeTaskResults: task.
	task executionData workerAttributes at: #id put: 'changed-worker'.
	result := runner checkResultNamed: check checkName.
	self
		assert: (result attempts first workerAttributes at: #id)
		equals: 'original-worker'.
	^ result
]
