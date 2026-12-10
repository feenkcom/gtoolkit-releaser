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
	| runner |
	self activateHelp ifTrue: [ ^ self ].
	self prepareParallelRun.
	runner := GtRlChecksRunner ciExamplesRunner.
	runner gemstoneRemoteExamples.
	^ self finishChecksRunner: runner
]
