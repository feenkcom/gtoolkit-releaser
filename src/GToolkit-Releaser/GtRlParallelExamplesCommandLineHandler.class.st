"
Runs the full release examples through {{gtClass:GtRlChecksRunner}} for Jenkins. It waits for the workers, writes a JUnit report, and exits with failure when checks fail or the run cannot complete.
"
Class {
	#name : #GtRlParallelExamplesCommandLineHandler,
	#superclass : #GtRlParallelCommandLineHandler,
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #accessing }
GtRlParallelExamplesCommandLineHandler class >> commandName [
	^ 'parallelReleaseBranchExamples'
]

{ #category : #running }
GtRlParallelExamplesCommandLineHandler >> activate [
	| runner machineConfiguration |
	self activateHelp ifTrue: [ ^ self ].
	self prepareParallelRun.
	runner := GtRlChecksRunner ciExamplesRunner.
	"Set a default maximum number of workers.
	May be overwritten by machine specific configuration."
	self setMaxWorkersFor: runner.
	machineConfiguration := GtRlFeenkCiChecksRunnerConfiguration
			configurationForInstanceId: GtRlEc2InstanceId current.
	runner
		startChecksFactory: GtRrChecksFactory new
		configuring: (self
				checksFactoryConfigurationFor: runner class
				machineConfiguration: machineConfiguration).
	^ self finishChecksRunner: runner
]
