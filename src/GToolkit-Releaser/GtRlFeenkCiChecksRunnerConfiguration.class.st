Class {
	#name : #GtRlFeenkCiChecksRunnerConfiguration,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #accessing }
GtRlFeenkCiChecksRunnerConfiguration class >> configurationForInstanceId: anInstanceId [
	^ self configurationForInstanceId: anInstanceId loggingTo: Stdio stdout
]

{ #category : #accessing }
GtRlFeenkCiChecksRunnerConfiguration class >> configurationForInstanceId: anInstanceId loggingTo: aStream [
	^ self
		configurationForMachineId: (self machineIdForInstanceId: anInstanceId)
		loggingTo: aStream
]

{ #category : #accessing }
GtRlFeenkCiChecksRunnerConfiguration class >> configurationForMachineId: aUuid [
	^ self configurationForMachineId: aUuid loggingTo: Stdio stdout
]

{ #category : #accessing }
GtRlFeenkCiChecksRunnerConfiguration class >> configurationForMachineId: aUuid loggingTo: aStream [
	| configuration label line |
	configuration := self machineConfigurations at: aUuid ifAbsent: [ nil ].
	label := configuration ifNil: [ 'default' ] ifNotNil: [ aUuid asString ].
	configuration ifNil: [ configuration := self defaultMachineConfiguration ].
	line := 'ChecksRunnerLog machine ID '
			, (STONJSON toString: (aUuid ifNotNil: [ aUuid asString ]))
			, ', selected configuration ' , (STONJSON toString: label) , String lf.
	aStream
		nextPutAll: line utf8Encoded;
		flush.
	^ configuration
]

{ #category : #configurations }
GtRlFeenkCiChecksRunnerConfiguration class >> configuredMachineConfiguration [
	^ [ :checksFactory :rlRunner | 
	Stdio stdout
		<< '8b47e7f5-f6ae-9fb1-a472-8ec20f629c57 checks runner configuration';
		lf;
		flush ]
]

{ #category : #configurations }
GtRlFeenkCiChecksRunnerConfiguration class >> defaultMachineConfiguration [
	^ [ :checksFactory :rlRunner | 
	self stdoutLog: 'GtRlChecksRunner: applying default configuration' ]
]

{ #category : #accessing }
GtRlFeenkCiChecksRunnerConfiguration class >> machineConfigurations [
	^ { 
		'8b47e7f5-f6ae-9fb1-a472-8ec20f629c57' ->
				[  :checksFactory :rlRunner |
					self stdoutLog: 'GtRlChecksRunner: applying linux x86 configuration'.
					rlRunner workerRunner
						managerStartupAndShutdown workerManager workerCountCalculator
							maxWorkers: 4.].
		'36f52f36-631d-5c27-e8fc-fd991611ccfb' ->
				[  :checksFactory :rlRunner |
					self stdoutLog: 'GtRlChecksRunner: applying linux aarch64 configuration'.
					rlRunner workerRunner
						managerStartupAndShutdown workerManager workerCountCalculator
							maxWorkers: 4.].
		'99b02e89-8a0f-d157-e85e-42a7e3e619fa' ->
				[  :checksFactory :rlRunner |
					self stdoutLog: 'GtRlChecksRunner: applying windows x86 configuration'.
					rlRunner workerRunner
						managerStartupAndShutdown workerManager 
							poolSize: 3.].
		} asDictionary
]

{ #category : #converting }
GtRlFeenkCiChecksRunnerConfiguration class >> machineIdForInstanceId: anInstanceId [
	| digest |
	anInstanceId ifNil: [ ^ nil ].
	digest := SHA256 hashMessage: anInstanceId utf8Encoded.
	^ UUID new
		uuidData: ((digest first: 16) bitXor: (digest last: 16));
		asString
]

{ #category : #private }
GtRlFeenkCiChecksRunnerConfiguration class >> stdoutLog: aString [

	Stdio stdout
		<< aString asString;
		lf.
]
