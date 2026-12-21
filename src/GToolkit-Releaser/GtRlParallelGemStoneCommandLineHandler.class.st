"
Runs the GToolkit-RemoteExamples-GemStone suite through {{gtMethod:GtRlChecksRunner>>#gemstoneRemoteExamples}} for Jenkins. It waits for the workers, writes a JUnit report, and exits with failure when checks fail or the run cannot complete.
"
Class {
	#name : #GtRlParallelGemStoneCommandLineHandler,
	#superclass : #GtRlParallelCommandLineHandler,
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #accessing }
GtRlParallelGemStoneCommandLineHandler class >> commandName [
	^ 'parallelGemStoneExamples'
]

{ #category : #activation }
GtRlParallelGemStoneCommandLineHandler >> activate [
	| configuration runner |
	self activateHelp ifTrue: [ ^ self ].
	self prepareParallelRun.
	configuration := [ :checksFactory :rlRunner |
		rlRunner class gemstoneRemoteExamplesFactory
			value: checksFactory value: rlRunner.
		rlRunner workerRunner managerStartupAndShutdown poolSize: 5.
		checksFactory ].
	runner := GtRlChecksRunner ciExamplesRunner.
	runner 
		startChecksFactory: GtRrChecksFactory new
		configuring: configuration.
	^ self finishChecksRunner: runner
]
