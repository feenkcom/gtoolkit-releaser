"
I include {{gtClass:Object}} extensions to simplify migration to new Pharo versions.
"
Class {
	#name : #ManifestGToolkitPharoMigrations,
	#superclass : #PackageManifest,
	#category : #'GToolkit-PharoMigrations-Manifest'
}

{ #category : #accessing }
ManifestGToolkitPharoMigrations class >> mustOnlyDependOn [
	^ {'Kernel'.
		'System-Support'}
]
