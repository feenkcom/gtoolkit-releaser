"
Examples for the Jenkins parallel example selection. They verify that {{gtClass:GtRlChecksRunner}} uses the dedicated release branch suite without the local pre-commit exclusions.
"
Class {
	#name : #GtRlChecksRunnerCiExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-ChecksRunner-Examples'
}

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
GtRlChecksRunnerCiExamples >> dedicatedReleaseBranchFactoryHonorsSkippedPackages [
	<gtExample>
	<timeLimit: 180000>
	| allFactory skippingFactory skippedPackage |
	allFactory := GtRrChecksFactory new.
	(GtRlChecksRunner dedicatedReleaseBranchExamplesFactorySkipping: #())
		value: allFactory
		value: GtRlChecksRunner new.
	skippedPackage := self class package name.
	skippingFactory := GtRrChecksFactory new.
	(GtRlChecksRunner
		dedicatedReleaseBranchExamplesFactorySkipping: {skippedPackage})
		value: skippingFactory
		value: GtRlChecksRunner new.
	self assert: skippingFactory tasks size < allFactory tasks size.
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
