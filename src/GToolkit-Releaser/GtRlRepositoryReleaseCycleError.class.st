Class {
	#name : #GtRlRepositoryReleaseCycleError,
	#superclass : #Error,
	#instVars : [
		'repositoriesChain',
		'repositoryRelease'
	],
	#category : #'GToolkit-Releaser'
}

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> cycleStartIndex [
	^ repositoriesChain reversed
		findFirst: [ :each | self matchesRepositoryRelease: each ]
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> dependencyPath [
	^ repositoriesChain reversed , {repositoryRelease}
]

{ #category : #views }
GtRlRepositoryReleaseCycleError >> gtDependencyCycleFor: aView [
	<gtView>
	<gtExceptionView>
	^ aView columnedList
		title: 'Dependency cycle';
		priority: 1;
		question: 'Which repository is repeated, and how did traversal reach it?';
		items: [ 1 to: self dependencyPath size ];
		column: 'Step' text: #asString weight: 0.4;
		column: 'Repository ID'
			text: [ :anIndex :aRow :_ :aTheme | 
				self
					highlightedText: (self repositoryLabelFor: (self dependencyPath at: anIndex))
					atStep: anIndex
					theme: aTheme ];
		column: 'Role'
			text: [ :anIndex :aRow :_ :aTheme | 
				self
					highlightedText: (self roleAtStep: anIndex)
					atStep: anIndex
					theme: aTheme ];
		send: [ :index | self dependencyPath at: index ]
]

{ #category : #views }
GtRlRepositoryReleaseCycleError >> highlightedText: aString atStep: anIndex theme: aBlTheme [
	| text |
	text := aString asRopedText.
	(anIndex = self cycleStartIndex or: [ anIndex = self dependencyPath size ])
		ifTrue: [ text foreground: aBlTheme status errorBackgroundColor ].
	^ text
]

{ #category : #initialization }
GtRlRepositoryReleaseCycleError >> initialize [
	super initialize.
	repositoriesChain := #()
]

{ #category : #testing }
GtRlRepositoryReleaseCycleError >> matchesRepositoryRelease: aRelease [
	aRelease = repositoryRelease ifTrue: [ ^ true ].
	((aRelease respondsTo: #repository)
		and: [ repositoryRelease respondsTo: #repository ]) ifFalse: [ ^ false ].
	(aRelease repository isNil or: [ repositoryRelease repository isNil ])
		ifTrue: [ ^ false ].
	^ aRelease repository id = repositoryRelease repository id
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> messageText [
	^ messageText
		ifNil: [ 'Circular dependency to repository: '
				, (self repositoryLabelFor: repositoryRelease) ]
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> repositoriesChain [
	^ repositoriesChain copy
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> repositoriesChain: aCollection [
	repositoriesChain := aCollection asArray copy
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> repositoryLabelFor: aRelease [
	(aRelease respondsTo: #repository) ifFalse: [ ^ aRelease printString ].
	aRelease repository ifNil: [ ^ aRelease printString ].
	^ aRelease repository id asString
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> repositoryRelease [
	^ repositoryRelease
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> repositoryRelease: aRepositoryRelease [
	repositoryRelease := aRepositoryRelease
]

{ #category : #accessing }
GtRlRepositoryReleaseCycleError >> roleAtStep: anIndex [
	| start |
	start := self cycleStartIndex.
	anIndex = self dependencyPath size
		ifTrue: [ ^ 'Attempted re-entry -> step ' , start asString ].
	anIndex = start ifTrue: [ ^ 'Cycle starts here' ].
	^ anIndex < start ifTrue: [ 'Leading path' ] ifFalse: [ 'Within cycle' ]
]
