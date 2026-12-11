"
Examples for the Jenkins parallel example selection. They verify that {{gtClass:GtRlChecksRunner}} uses the dedicated release branch suite without the local pre-commit exclusions.
"
Class {
	#name : #GtRlChecksRunnerCiExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #asserting }
GtRlChecksRunnerCiExamples >> assertMachineConfiguration: anExpectedBlock for: aMachineName [
	| configuration |
	configuration := GtRlChecksRunner configurationForMachineName: aMachineName.
	self assert: configuration numArgs equals: 2.
	self assert: configuration compiledBlock == anExpectedBlock compiledBlock.
	^ configuration
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> ciRunnerLimitsHeadlessWorkers [
	<gtExample>
	| runner |
	runner := GtRlChecksRunner ciExamplesRunner.
	self
		assert: (runner workerRunner managerStartupAndShutdown poolSize > 0)
		description: [ 'Worker runner pool size is: {1}'
				format: {runner workerRunner managerStartupAndShutdown poolSize} ].
	^ runner
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> cliMachineConfigurationRunsAfterReleaseBranchConfiguration [
	<gtExample>
	<timeLimit: 180000>
	| handler runner factory skippedPackage configuration calls customSchedulingTimes tasksAtCustomization checkNames |
	skippedPackage := self class package.
	handler := GtRlParallelExamplesCommandLineHandler
			commandLine: (CommandLineArguments withArguments: {'--skip-packages=' , skippedPackage name}).
	runner := GtRlChecksRunner new.
	factory := GtRrChecksFactory new.
	calls := 0.
	customSchedulingTimes := GtRrCheckSchedulingTimes new.

	configuration := handler
			checksFactoryConfigurationFor: runner class
			machineConfiguration: [ :aFactory :aRunner | 
				calls := calls + 1.
				self assert: aFactory == factory.
				self assert: aRunner == runner.
				self assert: aRunner retryFailingExamples.
				self assert: aFactory schedulingTimes == aRunner schedulingTimes.
				tasksAtCustomization := aFactory tasks.
				aFactory schedulingTimes: customSchedulingTimes.
				nil ].
	self assert: configuration numArgs equals: 2.
	self assert: calls equals: 0.
	self assert: (configuration value: factory value: runner) == factory.
	self assert: calls equals: 1.
	self assert: factory schedulingTimes == customSchedulingTimes.
	self assert: factory tasks equals: tasksAtCustomization.

	self
		assert: ((tasksAtCustomization select: [ :task | task isKindOf: GtRrClassExampleTask ])
				collect: #exampleClassName) asArray
		equals: (runner class soloTaskClasses collect: #name).
	checkNames := (tasksAtCustomization
			select: [ :task | task isKindOf: GtRrExplicitExampleTask ])
			flatCollect: #checkNames.
	self assert: checkNames isNotEmpty.
	self assert: (checkNames noneSatisfy: [ :each | each key = self class name ]).
	^ factory
]

{ #category : #'examples - machine configuration' }
GtRlChecksRunnerCiExamples >> daffyDuckMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlChecksRunner daffyDuckMachineConfiguration.
	self assertMachineConfiguration: configuration for: 'daffy-duck'.
	^ self assertMachineConfiguration: configuration for: 'ci-daffy-duck-01'
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> dedicatedReleaseBranchFactoryHonorsSkippedPackages [
	<gtExample>
	<timeLimit: 180000>
	| allFactory skippingFactory skippedPackage schedulingTimes checkNames allChecks skippedClassNames skippedChecks |
	skippedPackage := self class package.
	schedulingTimes := GtRrCheckSchedulingTimes new.
	allFactory := GtRrChecksFactory new.
	(GtRlChecksRunner
		dedicatedReleaseBranchExamplesFactorySkipping: #()
		schedulingTimes: schedulingTimes)
		value: allFactory
		value: GtRlChecksRunner new.
	skippingFactory := GtRrChecksFactory new.
	(GtRlChecksRunner
		dedicatedReleaseBranchExamplesFactorySkipping: {skippedPackage name}
		schedulingTimes: schedulingTimes)
		value: skippingFactory
		value: GtRlChecksRunner new.
	checkNames := [ :factory | 
		((factory tasks select: [ :task | task isKindOf: GtRrExplicitExampleTask ])
			flatCollect: #checkNames) asSet ].
	allChecks := checkNames value: allFactory.
	skippedClassNames := (skippedPackage definedClasses
			flatCollect: [ :each | 
				{each name.
					each classSide name} ]) asSet.
	skippedChecks := allChecks
			select: [ :each | skippedClassNames includes: each key ].
	self assert: skippedChecks isNotEmpty.
	self
		assert: (checkNames value: skippingFactory)
		equals: (allChecks difference: skippedChecks).
	^ skippingFactory
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> dedicatedReleaseBranchFactoryStartsWithSoloTasks [
	<gtExample>
	<timeLimit: 180000>
	| rlRunner factory soloClasses firstTasks |
	rlRunner := GtRlChecksRunner new.
	factory := GtRrChecksFactory new.
	GtRlChecksRunner dedicatedReleaseBranchExamplesFactory
		value: factory value: rlRunner.
	soloClasses := GtRlChecksRunner soloTaskClasses.
	firstTasks := factory tasks first: soloClasses size.
	self
		assert: (firstTasks allSatisfy: [ :task | task isKindOf: GtRrClassExampleTask ]).
	self
		assert: (firstTasks collect: #exampleClassName) asArray
		equals: (soloClasses collect: #name).
	^ factory
]

{ #category : #'examples - machine configuration' }
GtRlChecksRunnerCiExamples >> fallbackMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlChecksRunner defaultMachineConfiguration.
	{nil.
		''.
		Character tab asString.
		'ci-unrecognized-01'.
		'ci-DAFFY-DUCK-01'.
		'ci-daffy-duck-scooby-doo-01'}
		do: [ :each | self assertMachineConfiguration: configuration for: each ].
	^ configuration
]

{ #category : #'examples - machine configuration' }
GtRlChecksRunnerCiExamples >> gemstoneExamplesMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlChecksRunner gemstoneExamplesMachineConfiguration.
	self assertMachineConfiguration: configuration for: 'gemstone-examples'.
	^ self assertMachineConfiguration: configuration for: 'ci-gemstone-examples-01'
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> initializationFailureIsDetected [
	<gtExample>
	| runner process |
	runner := GtRlChecksRunner new.
	self assert: runner ciInitializationFailed not.
	process := [  ] fork.
	[ process isTerminated ] whileFalse: [ (Delay forMilliseconds: 1) wait ].
	runner instVarNamed: #initialisationProcess put: process.
	self assert: runner ciInitializationFailed.
	runner stats state: #running.
	self assert: runner ciInitializationFailed not.
	^ runner
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> junitReportForAllOutcomes [
	<gtExample>
	| handler passing failing error skipped results xml document |
	handler := GtRlParallelExamplesCommandLineHandler new.
	passing := PharoLinkTestCasePass new
			initializeTestCaseClassName: 'PassingExamples' selector: #passes;
			yourself.
	failing := PharoLinkTestCaseFailure new
			initializeTestCaseClassName: 'FailingExamples' selector: #fails;
			initializeExceptionClass: AssertionFailure
				messageText: 'bad <value>'
				trace: 'trace & detail';
			yourself.
	error := PharoLinkTestCaseError new
			initializeTestCaseClassName: 'ErrorExamples' selector: #errors;
			initializeExceptionClass: Error
				messageText: 'boom'
				trace: 'stack';
			yourself.
	skipped := PharoLinkTestCaseSkip new
			initializeTestCaseClassName: 'SkippedExamples' selector: #skips;
			yourself.
	results := {#PassingExamples -> #passes -> passing.
			#FailingExamples -> #fails -> failing.
			#ErrorExamples -> #errors -> error.
			#SkippedExamples -> #skips -> skipped.
			#MissingExamples -> #missing -> nil}.
	xml := String
			streamContents: [ :stream | handler writeJUnitFor: results on: stream ].
	document := XMLDOMParser parse: xml.
	self
		assert: (xml includesSubstring: 'tests="5" failures="1" errors="2" skipped="1"').
	self assert: (xml includesSubstring: 'bad &lt;value>').
	self assert: document notNil.
	^ document
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> machineConfigurationDiagnostics [
	<gtExample>
	| diagnostics name configuration |
	diagnostics := ByteArray new writeStream.
	name := 'ci-scooby-doo-' , (Character codePoint: 955) asString , String lf.
	configuration := GtRlChecksRunner
			configurationForMachineName: name
			loggingTo: diagnostics.
	self
		assert: configuration compiledBlock
				== GtRlChecksRunner scoobyDooMachineConfiguration compiledBlock.
	self
		assert: diagnostics contents utf8Decoded
		equals: 'Checks runner machine name "ci-scooby-doo-'
				, (Character codePoint: 955) asString
				, '\n", matching configuration keys ["scooby-doo"]' , String lf.
	^ diagnostics contents utf8Decoded
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> parallelExamplesCommandLineHandlerIsDiscoverable [
	<gtExample>
	| handlers |
	handlers := CommandLineHandler allHandlers.
	self assert: GtRlParallelCommandLineHandler isAbstract.
	self assert: (handlers includes: GtRlParallelCommandLineHandler) not.
	self assert: (handlers includes: GtRlParallelExamplesCommandLineHandler).
	self
		assert: GtRlParallelExamplesCommandLineHandler commandName
		equals: 'parallelReleaseBranchExamples'.
	^ GtRlParallelExamplesCommandLineHandler
]

{ #category : #examples }
GtRlChecksRunnerCiExamples >> parallelGemStoneExamplesCommandLineHandlerIsDiscoverable [
	<gtExample>
	| commandLine handler |
	commandLine := CommandLineArguments
			withArguments: #('parallelGemStoneExamples').
	handler := (PharoCommandLineHandler commandLine: commandLine) selectedHandler.
	self assert: handler equals: GtRlParallelGemStoneCommandLineHandler.
	^ handler
]

{ #category : #'examples - machine configuration' }
GtRlChecksRunnerCiExamples >> peterPanMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlChecksRunner peterPanMachineConfiguration.
	self assertMachineConfiguration: configuration for: 'peter-pan'.
	^ self assertMachineConfiguration: configuration for: 'ci-peter-pan-01'
]

{ #category : #'examples - machine configuration' }
GtRlChecksRunnerCiExamples >> scoobyDooMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlChecksRunner scoobyDooMachineConfiguration.
	self assertMachineConfiguration: configuration for: 'scooby-doo'.
	^ self assertMachineConfiguration: configuration for: 'ci-scooby-doo-01'
]
