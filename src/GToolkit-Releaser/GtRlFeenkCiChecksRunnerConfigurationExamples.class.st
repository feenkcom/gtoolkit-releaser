Class {
	#name : #GtRlFeenkCiChecksRunnerConfigurationExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #examples }
GtRlFeenkCiChecksRunnerConfigurationExamples >> defaultMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlFeenkCiChecksRunnerConfiguration
			defaultMachineConfiguration.
	self assert: configuration isBlock.
	self assert: configuration numArgs equals: 2.
	^ configuration
]

{ #category : #examples }
GtRlFeenkCiChecksRunnerConfigurationExamples >> deterministicMachineId [
	<gtExample>
	| machineId |
	machineId := GtRlFeenkCiChecksRunnerConfiguration
			machineIdForInstanceId: 'synthetic-instance-42'.
	self assert: machineId isString.
	self assert: machineId equals: '55247ae4-2cae-579b-31fd-14abe406a754'.
	self
		assert: (GtRlFeenkCiChecksRunnerConfiguration
				machineIdForInstanceId: 'synthetic-instance-42')
		equals: machineId.
	self
		assert: (GtRlFeenkCiChecksRunnerConfiguration
				machineIdForInstanceId: 'synthetic-instance-43') ~= machineId.
	^ machineId
]

{ #category : #examples }
GtRlFeenkCiChecksRunnerConfigurationExamples >> fallbackInstanceConfiguration [
	<gtExample>
	| configuration |
	configuration := self defaultMachineConfiguration.
	{''.
		'synthetic-instance-42'.
		'synthetic-instance-42' , String lf.
		'prefix-synthetic-instance-42'}
		do: [ :instanceId | 
			self
				assert: (GtRlFeenkCiChecksRunnerConfiguration
						configurationForInstanceId: instanceId
						loggingTo: ByteArray new writeStream) compiledBlock
						== configuration compiledBlock ].
	^ configuration
]

{ #category : #examples }
GtRlFeenkCiChecksRunnerConfigurationExamples >> machineConfigurationDiagnostics [
	<gtExample>
	| diagnostics text machineId |
	diagnostics := ByteArray new writeStream.
	machineId := '8b47e7f5-f6ae-9fb1-a472-8ec20f629c57'.
	GtRlFeenkCiChecksRunnerConfiguration
		configurationForMachineId: machineId
		loggingTo: diagnostics.
	GtRlFeenkCiChecksRunnerConfiguration
		configurationForInstanceId: 'synthetic-instance-42'
		loggingTo: diagnostics.
	GtRlFeenkCiChecksRunnerConfiguration
		configurationForInstanceId: nil
		loggingTo: diagnostics.
	text := diagnostics contents utf8Decoded.
	self
		assert: text
		equals: 'ChecksRunnerLog machine ID "8b47e7f5-f6ae-9fb1-a472-8ec20f629c57", selected configuration "8b47e7f5-f6ae-9fb1-a472-8ec20f629c57"'
				, String lf
				, 'ChecksRunnerLog machine ID "55247ae4-2cae-579b-31fd-14abe406a754", selected configuration "default"'
				, String lf
				, 'ChecksRunnerLog machine ID null, selected configuration "default"'
				, String lf.
	self assert: (text includesSubstring: 'synthetic-instance-42') not.
	^ text
]

{ #category : #examples }
GtRlFeenkCiChecksRunnerConfigurationExamples >> nilMachineConfiguration [
	<gtExample>
	| configuration |
	self
		assert: (GtRlFeenkCiChecksRunnerConfiguration machineIdForInstanceId: nil) isNil.
	configuration := GtRlFeenkCiChecksRunnerConfiguration
			configurationForInstanceId: nil
			loggingTo: ByteArray new writeStream.
	self
		assert: configuration compiledBlock == self defaultMachineConfiguration compiledBlock.
	^ configuration
]

{ #category : #examples }
GtRlFeenkCiChecksRunnerConfigurationExamples >> unknownMachineConfiguration [
	<gtExample>
	| configuration |
	configuration := GtRlFeenkCiChecksRunnerConfiguration
			configurationForMachineId: self deterministicMachineId
			loggingTo: ByteArray new writeStream.
	self
		assert: configuration compiledBlock == self defaultMachineConfiguration compiledBlock.
	^ configuration
]
