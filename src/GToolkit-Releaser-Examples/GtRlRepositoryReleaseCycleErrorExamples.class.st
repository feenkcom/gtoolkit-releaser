Class {
	#name : #GtRlRepositoryReleaseCycleErrorExamples,
	#superclass : #Object,
	#traits : 'TAssertable',
	#classTraits : 'TAssertable classTrait',
	#category : #'GToolkit-Releaser-Examples-Examples'
}

{ #category : #support }
GtRlRepositoryReleaseCycleErrorExamples >> cycleWith: releases attempting: aRelease [
	| context caught |
	context := GtRlReleaseTraversalContext new.
	releases do: [ :each | context pushRepository: each ].
	[ context ensureNoRecursioErrorFor: aRelease ]
		on: GtRlRepositoryReleaseCycleError
		do: [ :error | caught := error ].
	self assert: caught notNil.
	self assert: caught repositoryRelease identicalTo: aRelease.
	self assert: caught repositoriesChain size equals: releases size.
	^ caught
]

{ #category : #examples }
GtRlRepositoryReleaseCycleErrorExamples >> cycleWithLeadingPath [
	<gtExample>
	| a b c error |
	a := self releaseNamed: 'a'.
	b := self releaseNamed: 'b'.
	c := self releaseNamed: 'c'.
	error := self
			cycleWith: {a.
					b.
					c}
			attempting: b.
	self
		assert: error dependencyPath
		equals: {a.
				b.
				c.
				b}.
	self assert: error cycleStartIndex equals: 2.
	self assert: (error roleAtStep: 1) equals: 'Leading path'.
	self assert: (error roleAtStep: 2) equals: 'Cycle starts here'.
	self assert: (error roleAtStep: 3) equals: 'Within cycle'.
	self assert: (error roleAtStep: 4) equals: 'Attempted re-entry -> step 2'.
	^ error
]

{ #category : #examples }
GtRlRepositoryReleaseCycleErrorExamples >> dependencyCycleView [
	<gtExample>
	| error view |
	error := self cycleWithLeadingPath.
	view := error gtDependencyCycleFor: GtPhlowView empty.
	self assert: (GtPhlowViewTester new testView: view) isOk.
	self assert: error gtExceptionDebuggerSpecification canEnableDebugger value.
	^ error
]

{ #category : #examples }
GtRlRepositoryReleaseCycleErrorExamples >> distinctReleasesWithSameRepositoryId [
	<gtExample>
	| first second error |
	first := self releaseNamed: 'a'.
	second := self releaseNamed: 'a'.
	self deny: first identicalTo: second.
	error := self cycleWith: {first} attempting: second.
	self assert: error cycleStartIndex equals: 1.
	self assert: (error dependencyPath at: 1) identicalTo: first.
	self assert: error dependencyPath last identicalTo: second.
	^ error
]

{ #category : #examples }
GtRlRepositoryReleaseCycleErrorExamples >> immediateCycle [
	<gtExample>
	| release error |
	release := self releaseNamed: 'a'.
	error := self cycleWith: {release} attempting: release.
	self
		assert: error dependencyPath
		equals: {release.
				release}.
	self assert: error cycleStartIndex equals: 1.
	^ error
]

{ #category : #examples }
GtRlRepositoryReleaseCycleErrorExamples >> plainObjectCycle [
	<gtExample>
	| object error |
	object := Object new.
	error := self cycleWith: {object} attempting: object.
	self assert: error cycleStartIndex equals: 1.
	self assert: (error repositoryLabelFor: object) equals: object printString.
	self assert: error messageText notEmpty.
	^ error
]

{ #category : #support }
GtRlRepositoryReleaseCycleErrorExamples >> releaseNamed: aName [
	^ GtRlRepositoryRelease new
		repository: (GtRlRepository new
				loadSpecification: (GtRlRepositoryLoadSpecification fromUrlString: 'some://nice/' , aName , '/src'));
		yourself
]

{ #category : #examples }
GtRlRepositoryReleaseCycleErrorExamples >> snapshotSurvivesStackChanges [
	<gtExample>
	| stack release error |
	release := self releaseNamed: 'a'.
	stack := Stack new.
	stack push: release.
	error := GtRlRepositoryReleaseCycleError new
			repositoriesChain: stack;
			repositoryRelease: release;
			yourself.
	stack pop.
	self assert: error repositoriesChain equals: {release}.
	error repositoriesChain at: 1 put: nil.
	self assert: error repositoriesChain first identicalTo: release.
	^ error
]
