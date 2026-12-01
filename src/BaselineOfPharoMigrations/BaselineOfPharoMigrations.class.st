Class {
	#name : #BaselineOfPharoMigrations,
	#superclass : #BaselineOf,
	#category : #BaselineOfPharoMigrations
}

{ #category : #'as yet unclassified' }
BaselineOfPharoMigrations >> baseline: spec [
	<baseline>
	spec for: #common do: [ spec package: 'GToolkit-PharoMigrations' ]
]
