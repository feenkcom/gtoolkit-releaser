Class {
	#name : #GtRlCheckResultLoggingWorker,
	#superclass : #GtRrWorker,
	#category : #'GToolkit-Releaser-Examples-Support'
}

{ #category : #private }
GtRlCheckResultLoggingWorker >> resetLoggers [
	^ self
]

{ #category : #accessing }
GtRlCheckResultLoggingWorker >> stopExampleLogger [
	logger
		ifNotNil: [ logger
				stop;
				close ]
]
