Class {
	#name : #GtRlChecksRunner,
	#superclass : #Object,
	#instVars : [
		'sharedAccess',
		'workerRunner',
		'inImageRunner',
		'jobs',
		'times',
		'taskResults',
		'checkResults',
		'checkFailures',
		'checkSkips',
		'enqueueSubmitCount',
		'enqueueRunCount',
		'stats',
		'initialisationProcess',
		'retryStrategy',
		'retryFailingExamples',
		'workers',
		'workerSources',
		'artifactsDirectory'
	],
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #'instance creation' }
GtRlChecksRunner class >> checksFactory: aGtRrChecksFactory [
	"Run the examples in the supplied factory"

	^ self new startChecksFactory: aGtRrChecksFactory
]

{ #category : #'examples - ci' }
GtRlChecksRunner class >> ciExamples [
	^ self ciExamplesSkipping: self defaultSkippedPackageNames
]

{ #category : #ci }
GtRlChecksRunner class >> ciExamplesFactory [
	^ self dedicatedReleaseBranchExamplesFactory
]

{ #category : #ci }
GtRlChecksRunner class >> ciExamplesRunner [
	| runner |
	runner := self new.
	runner retryStrategy: GtRlChecksRunnerWorkerOnlyRetryStrategy new.
	^ runner
]

{ #category : #'examples - ci' }
GtRlChecksRunner class >> ciExamplesSkipping: aCollectionOfPackageNames [
	^ self ciExamplesRunner
		startChecksFactory: GtRrChecksFactory new
		configuring: (self dedicatedReleaseBranchExamplesFactorySkipping: aCollectionOfPackageNames)
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> dedicatedReleaseBranchExamples [
	"Run the dedicated release branch examples"

	^ self 
		startChecksFactory: GtRrChecksFactory new 
		configuring: self dedicatedReleaseBranchExamplesFactory.
]

{ #category : #'examples - ci' }
GtRlChecksRunner class >> dedicatedReleaseBranchExamplesFactory [
	"Answer a block that configures tje supplied GtRrChecksFactory with the dedicatedReleaseBranch examples"

	^ self
		dedicatedReleaseBranchExamplesFactorySkipping: self defaultSkippedPackageNames
]

{ #category : #'examples - ci' }
GtRlChecksRunner class >> dedicatedReleaseBranchExamplesFactorySkipping: aCollectionOfPackageNames [
	"Answer a block that configures the factory with the release-branch examples outside the skipped packages."

	^ self
		dedicatedReleaseBranchExamplesFactorySkipping: aCollectionOfPackageNames
		schedulingTimes: nil
]

{ #category : #'examples - ci' }
GtRlChecksRunner class >> dedicatedReleaseBranchExamplesFactorySkipping: aCollectionOfPackageNames schedulingTimes: aGtRrCheckSchedulingTimes [
	"Configure the factory with the release-branch examples. Use the runner's scheduling times when none are supplied."

	^ [ :checksFactory :rlRunner | 
	| baselineProject packages allPackageNames classNames |
	rlRunner retryFailingExamples: true.
	rlRunner retryStrategy taskRetryStrategy maxRetries: 2.

	baselineProject := BaselineOfGToolkit fullBaselineProject.
	packages := baselineProject
			withAllContainedRPackagesSelect: [ :aPackage | aPackage gtExamplesAllContained isNotEmpty ].

	allPackageNames := packages collect: [ :aPackage | aPackage name ].
	allPackageNames := allPackageNames difference: aCollectionOfPackageNames.

	classNames := (allPackageNames
			flatCollect: [ :pName | 
				(self class packageOrganizer packageNamed: pName) gtExamplesAllContained
					collect: [ :each | each receiverClass instanceSide name ] ]) asSet.
	classNames := classNames difference: (self soloTaskClasses collect: #name).

	checksFactory
		schedulingTimes: (aGtRrCheckSchedulingTimes ifNil: [ rlRunner schedulingTimes ]).
	checksFactory
		addExampleClasses: (classNames collect: [ :className | self class environment at: className ]).
	checksFactory groupTasksByTime.
	checksFactory
		addTasksFirst: (self soloTaskClasses
				collect: [ :each | GtRrClassExampleTask exampleClassName: each name ]).
	checksFactory ]
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> defaultSkippedPackageNames [
	"Package names are Symbols: the users compare this list with package names (difference:, asSet =)"
	^ #(
	#'GToolkit-Boxer'
	#'Sparta-Cairo'
	#'Sparta-Skia'
	#'GToolkit-RemoteExamples-GemStone'
	#'PythonBridge-Pharo'
	#'GToolkit-Editor'
	#'GToolkit-Pharo-Coder-Examples-RustEditor'
	#'GToolkit4PetitParser2-RustEditor'
	#'Gt4CSS-Examples-RustEditor'
	)
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> fromArtifactsFile: aStonFile [
	| file |
	file := aStonFile asFileReference.
	^ (file readStreamDo: [ :stream | STON fromStream: stream ])
		useArtifactsDirectory: file parent;
		yourself
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> gemstoneRemoteExamplesFactory [

	^ [ :checksFactory :rlRunner |

	rlRunner retryFailingExamples: true.
	rlRunner retryStrategy taskRetryStrategy maxRetries: 2.

	checksFactory
		retryStrategy: GtRlChecksRunnerWorkerOnlyRetryStrategy new;
		addExamplePackages: {'GToolkit-RemoteExamples-GemStone' asPackage}.
	checksFactory 
		schedulingTimes: rlRunner schedulingTimes;
		groupTasksByTime.
	checksFactory ].
]

{ #category : #accessing }
GtRlChecksRunner class >> knownErrors [

	^ {
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithBranchStrategyOnOneVersionRepo.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWorkflowWithDedicatedBranchForSecondVersion.
	#GtRlLeafRepositoryReleaseExamples -> #basicReleaseStructureWithExistingTag.
	#GtRlLeafRepositoryReleaseExamples -> #projectStructureWithThreeDependencies.
	#GtRlLeafRepositoryReleaseExamples -> #projectWithOneReleasedVersionAndChanges.
	#GtRlLeafRepositoryReleaseExamples -> #projectBWithNoVersion.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithLoadedTagStrategyOnSingleRepoUsingConfig.
	#GtRlLeafRepositoryReleaseExamples -> #projectWithOneReleasedVersionAndNewCommit.
	#GtRlLeafRepositoryReleaseExamples -> #projectAWithNoVersion.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithBranchStrategyOnNoVersionRepo.
	#LeSnippetStateExtractorExamples -> #extractCommonStateForAllSnippetTypes.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWorkflowWithDedicatedBranchForInitialVersion.
	#GtRlLeafRepositoryReleaseExamples -> #printBaselineCodeReleaseForFourRepositoriesWithNewCommit.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithBranchStrategyForcingReleaseOnOneVersionRepo.
	#GtRlLeafRepositoryReleaseExamples -> #projectStructureWithOneChildDependency.
	#GtRlLeafRepositoryReleaseExamples -> #projectWithOneReleasedVersionAndNoChanges.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithLoadedTagStrategyOnSingleRepo.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWorkflowWithLatestCommitForInitialVersion.
	#GtRlLeafRepositoryReleaseExamples -> #basicReleaseStructureWithNoVersions.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWorkflowWithLoadedTagForSingleRepoUsingConfig.
	#GtRlLeafRepositoryReleaseExamples -> #basicReleaseWithBranchStrategyOnNoVersionsRepo.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithBranchStrategyOnOneVersionRepoWithNewCommit.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWorkflowWithLoadedTagForSingleRepo.
	#GtRlLeafRepositoryReleaseExamples -> #basicReleaseWithLatestCommitStrategyOnNoVersionRepo.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWithLatestCommitStrategyOnNoVersionRepo.
	#GtRlLeafRepositoryReleaseExamples -> #projectWithTagAndNoVersion.
	#LeSnippetStateExtractorExamples -> #extractCommonStateForAllEmptySnippetTypes.
	#LeSnippetStateExtractorExamples -> #extractSpecificStateForAllEmptySnippetTypes.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectWithOneReleasedVersionAndChanges.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWithHeadCommitChildRepositoryWithNoChange.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectWithOneReleasedVersionAndNoChanges.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWithHeadCommitChildRepository.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectWithTagAndNoVersion.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectAWithNoVersion.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectWithOneReleasedVersionAndNewCommit.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWorkflowForHeadCommitChild.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectBWithNoVersion.
	#GtRlDedicatedBranchRootReleaseExamples -> #printMetacelloBaselineCodeReleaseForFourRepositoriesWithNewCommit.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWorkflowForMultipleRepositoriesWithNewCommit.
	#GtRlDedicatedBranchRootReleaseExamples -> #printBaselineCodereleaseForFourRepositoriesWithNoVersionAndNoNewChanges.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectStructureWithThreeDependencies.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseForFourRepositoriesWithNewCommit.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWorkflowForInitialVersionInMultipleRepositories.
	#GtRlDedicatedBranchRootReleaseExamples -> #projectStructureWithOneChildDependency.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseForFourRepositoriesWithNoVersionAndNoNewChanges.
	#GtRlDedicatedBranchRootReleaseExamples -> #printBaselineCodeReleaseForFourRepositoriesWithNewCommit.
	#GtRlDedicatedBranchRootReleaseExamples -> #printBaselineCodeReleaseWithHeadCommitChildRepository.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWithHeadCommitChildRepositoryWithNewCommit.
	#GtRlDedicatedBranchRootReleaseExamples -> #releaseWorkflowForHeadCommitChildWithNewCommit.
	#GtRlReleaserExamples -> #projectBWithNoVersion.
	#GtRlReleaserExamples -> #projectWithOneReleasedVersionAndNewCommit.
	#GtRlReleaserExamples -> #projectAWithNoVersion.
	#GtRlReleaserExamples -> #projectWithTagAndNoVersion.
	#GtRlReleaserExamples -> #projectStructureWithOneChildDependency.
	#GtRlReleaserExamples -> #projectWithOneReleasedVersionAndChanges.
	#GtRlReleaserExamples -> #projectStructureWithThreeDependencies.
	#GtRlReleaserExamples -> #projectWithOneReleasedVersionAndNoChanges.
	#GtRlLeafRepositoryReleaseExamples -> #releaseWorkflowWithDedicatedBranchForSecondForcedVersion.
	#GtRlLeafRepositoryReleaseExamples -> #basicReleaseWithLoadedTagStrategyOnSingleRepo.
	}
]

{ #category : #accessing }
GtRlChecksRunner class >> knownFailures [

	^ {
	#GtInspectorScripterExamples -> #stackMachineV1WithCodeEvaluated.
	#GtWardleyMapDecoratorWithScripterExamples -> #mapWithLepiterPageAction_ClickOnMapCanvasDecorator.
	#LeDatabaseByScripterExamples -> #scripterWithLinkClicked.
	#GtWorldByScripterExamples -> #executeInspectorPlaygroundSnippetInTheThirdPage.
	#GtWorldByScripterExamples -> #worldSpotter_ResizeVertically.
	#GtWorldByScripterExamples -> #executePlaygroundSnippet.
	#GtWorldByScripterExamples -> #clickBackOnPlaygroundInTheFirstPane.
	#GtWorldByScripterExamples -> #displayClassHierarchyDropdownInSecondPane_SelectAnotherClass.
	#GtWorldByScripterExamples -> #browsePackageInSecondPane.
	#GtWorldByScripterExamples -> #displayClassHierarchyDropdownInSecondPane.
	#GtWorldByScripterExamples -> #worldSpotter_ResizeVertically_ClosePressingEscape.
	#GtWorldByScripterExamples -> #worldSpotter_ResizeVertically_ClosePressingEscape_ResizeSecondTime.
	#GtWorldByScripterExamples -> #displayRustObjectDefiningMethodContextMenu.
	#GtWorldByScripterExamples -> #clickOnInspectorInTheSecondPane.
	#GtWorldByScripterExamples -> #typeSnippetInPlayground.
	#GtWorldByScripterExamples -> #clickOnPackageEditableNameInSecondPane.
	#GtWorldByScripterExamples -> #displayClassHierarchyDropdownInSecondPane_SelectAnotherClass_closePinnedMenu.
	#GtWorldByScripterExamples -> #displayRustObjectDefiningMethodContextMenu_hoverDefiningMethod.
	#GtWorldByScripterExamples -> #createInstanceTwiceDisplayingTheSecondTab.
	#GtWorldByScripterExamples -> #cannotClickOnCoderIssue.
	#GtWorldByScripterExamples -> #clickAgainOnPackageEditableNameInTheFirstPane.
	#GtWorldByScripterExamples -> #selectClassInSecondPane.
	#GtWorldByScripterExamples -> #displayRustObjectDefiningMethodContextMenu_inspectDefiningMethod.
	#GtWorldByScripterExamples -> #inspectRustRemoteObject.
	}
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> preCommitExamples [
	"Run the dedicated release branch examples, 
	minus checks that are known to fail in this environment,
	but should still pass in the CI."

	^ self new preCommitExamples
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> preCommitExamplesFactory [

	^ [ :checksFactory :rlRunner |
	| tasks checkNames |

	rlRunner retryStrategy: GtRlChecksRunnerWorkerOnlyRetryStrategy new.
	self dedicatedReleaseBranchExamplesFactory
		value: checksFactory value: rlRunner.
	tasks := checksFactory tasks.
	tasks 
		select: [ :task | task class = GtRrExplicitExampleTask ]
		thenDo: [ :task |
			checkNames := task checkNames asOrderedCollection.
			checkNames
				removeAllFoundIn: self knownFailures;
				removeAllFoundIn: self knownErrors.
			task checkNames: checkNames asArray.
	checksFactory ] ].
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> remoteRunnerExamples [
	"Run the RemoteRunner examples"

	^ self startChecksFactory: self remoteRunnerFactory
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> remoteRunnerFactory [
	"Answer a GtRrChecksFactory with the dedicatedReleaseBranch examples"
	| allPackageNames factory examples |
	
	allPackageNames := #('RemoteRunner').
	allPackageNames := allPackageNames difference: self defaultSkippedPackageNames.

	examples := allPackageNames flatCollect: [ :pName | 
		(self class packageOrganizer packageNamed: pName) gtExamplesAllContained ].

	factory := GtRrChecksFactory new.
	factory addExampleTestNames: 
		(examples collect: [ :each | each providerClass name -> each selector ]).
	^ factory
]

{ #category : #accessing }
GtRlChecksRunner class >> soloTaskClasses [
	^ {GtObjectClipboardExamples.
		GtInspectorScripterExamples}
]

{ #category : #'instance creation' }
GtRlChecksRunner class >> startChecksFactory: aGtRrChecksFactory [
	"Run the examples in the supplied factory"

	^ self new startChecksFactory: aGtRrChecksFactory
]

{ #category : #running }
GtRlChecksRunner class >> startChecksFactory: aGtRrChecksFactory configuring: aBlock [
	"Run a factory configured after the runner is available."

	^ self new startChecksFactory: aGtRrChecksFactory configuring: aBlock
]

{ #category : #private }
GtRlChecksRunner >> addAnnouncement: anAnnouncement task: aTaskAnnouncement to: aCheckResult [
	| worker |
	worker := self workerForTask: aTaskAnnouncement.
	^ aCheckResult
		addAnnouncement: anAnnouncement
		task: aTaskAnnouncement
		worker: worker
		logs: (aTaskAnnouncement
				ifNil: [ #() ]
				ifNotNil: [ self logReferencesForTask: aTaskAnnouncement worker: worker ])
]

{ #category : #private }
GtRlChecksRunner >> addTaskResult: aTaskCompletedAnnouncement [

	^ taskResults add: aTaskCompletedAnnouncement
]

{ #category : #accessing }
GtRlChecksRunner >> artifactsDirectory [
	^ artifactsDirectory
]

{ #category : #accessing }
GtRlChecksRunner >> checkNames [
	"Answer the collection of checks that are run"

	^ self initialJob checkNames
]

{ #category : #accessing }
GtRlChecksRunner >> checkResultNamed: aCheckName [
	^ self
		critical: [ | result previous |
			result := checkResults at: aCheckName ifAbsent: [ nil ].
			(result isKindOf: GtRlCheckResult)
				ifTrue: [ result ]
				ifFalse: [ previous := result
							ifNil: [ checkSkips removeKey: aCheckName ifAbsent: [ #() ] ].
					result := GtRlCheckResult new
							checkName: aCheckName;
							yourself.
					previous
						do: [ :each | 
							| task |
							task := taskResults
									detect: [ :entry | (entry taskResult ifNil: [ #() ]) anySatisfy: [ :check | check == each ] ]
									ifNone: [ nil ].
							self
								addAnnouncement: each
								task: task
								to: result ].
					checkResults at: aCheckName put: result.
					result ] ]
]

{ #category : #initialization }
GtRlChecksRunner >> checksFactory: aGtRrChecksFactory [
	"Renamed to #startChecksFactory:"
	
	^ self startChecksFactory: aGtRrChecksFactory
]

{ #category : #ci }
GtRlChecksRunner >> ciInitializationFailed [
	^ initialisationProcess notNil
		and: [ initialisationProcess isTerminated and: [ stats state = #notStarted ] ]
]

{ #category : #ci }
GtRlChecksRunner >> ciResults [
	^ self
		critical: [ self checkNames
				collect: [ :name | 
					| results |
					results := checkResults
							at: name
							ifPresent: [ :value | (self checkResultNamed: name) announcements ]
							ifAbsent: [ checkSkips at: name ifAbsent: [ #() ] ].
					name -> (results isEmpty ifTrue: [ nil ] ifFalse: [ results last ]) ] ]
]

{ #category : #accessing }
GtRlChecksRunner >> completedTasks [

	^ jobs flatCollect: #tasks
]

{ #category : #private }
GtRlChecksRunner >> critical: aBlock [

	^ sharedAccess critical: aBlock
]

{ #category : #initialization }
GtRlChecksRunner >> defaultTaskTimeout [
	^ 5 minutes
]

{ #category : #accessing }
GtRlChecksRunner >> errorNames [
	"Answer a collection of check names that errored in the last run"

	^ self errorResults collect: [ :each |
		each checkName ]
]

{ #category : #accessing }
GtRlChecksRunner >> errorResults [

	^ self critical:
		[ (checkFailures collect: #last as: Array)
			select: [ :each | each isError ] ].
]

{ #category : #accessing }
GtRlChecksRunner >> failureNames [
	"Answer a collection of check names that failed in the last run"

	^ self failureResults collect: [ :each |
		each checkName ]
]

{ #category : #accessing }
GtRlChecksRunner >> failureResults [

	^ self critical:
		[ (checkFailures collect: #last as: Array)
			select: [ :each | each isFailure ] ].
]

{ #category : #accessing }
GtRlChecksRunner >> failuresByPackage [
	| dict |
	dict := self critical:
		[ checkFailures keys groupedBy: [ :assoc |
			(self class environment classOrTraitNamed: assoc key) package ] ].

	"Replace array of associations with array of results?"

	^ dict.
]

{ #category : #private }
GtRlChecksRunner >> finishUp [
	"Shut the receiver down.
	Fork the process as this is typically called from a worker notification,
	and shutting down the runner will terminate the process."

	[ stats
		state: #stopping;
		endTime: DateAndTime now;
		notifyUpdate.
	self updateSchedulingTimes.
	self stopRunners.
	stats
		state: #finished;
		notifyUpdate ]
			forkNamed: 'GtRlChecksRunner finishUp'.
]

{ #category : #running }
GtRlChecksRunner >> gemstoneRemoteExamples [
	"Run the examples from GToolkit-RemoteExamples-GemStone."

	self workerRunner managerStartupAndShutdown poolSize: 3.
	^ self startChecksFactory: GtRrChecksFactory new
		configuring: self class gemstoneRemoteExamplesFactory.
]

{ #category : #'gt - extensions' }
GtRlChecksRunner >> gtClusterExamplesReportFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		tooltip: 'Open cluster examples report';
		action: [ :element | 
			jobs
				ifNotEmpty: [ element phlow spawnObject: (GtRrClusterExamplesReport forJob: self initialJob) ] ]
]

{ #category : #ui }
GtRlChecksRunner >> gtErrorsFor: aView [
	<gtView>
	^ aView list
		title: 'Errors';
		priority: 21;
		question: 'Which check results explain the current errors?';
		items: [ self errorResults ];
		send: [ :announcement | self checkResultNamed: announcement checkName ];
		actionUpdateButton
]

{ #category : #ui }
GtRlChecksRunner >> gtFailuresByPackageFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Failures by package';
		priority: 40;
		items: [ self failuresByPackage associations sorted: #name ascending ];
		column: 'Package' text: [ :item | item key ];
		column: 'Number' text: [ :item | item value size ];
		send: [ :item | item value collect: [ :each | self checkResultNamed: each ] ];
		actionUpdateButton
]

{ #category : #ui }
GtRlChecksRunner >> gtFailuresFor: aView [
	<gtView>
	^ aView list
		title: 'Failures';
		priority: 20;
		question: 'Which check results explain the current failures?';
		items: [ self failureResults ];
		send: [ :announcement | self checkResultNamed: announcement checkName ];
		actionUpdateButton
]

{ #category : #ui }
GtRlChecksRunner >> gtHeadlessWorkerSummaryFor: aView [
	<gtView>

	^ aView forward
		title: 'Headless Runner';
		priority: 15;
		object: [ workerRunner ];
		view: #gtSummaryFor:
]

{ #category : #ui }
GtRlChecksRunner >> gtLiveFor: aView [
	<gtView>

	^ aView forward
		  title: 'Summary';
		  priority: 10;
		  object: [ stats ];
		  view: #gtSummaryFor:
]

{ #category : #'gt - views' }
GtRlChecksRunner >> gtRetriedExamplesFor: aView [
	<gtView>
	^ aView list
		title: 'Retried Examples';
		priority: 22;
		items: [ self retriedCheckNames ];
		itemText: [ :checkName | checkName key , '>>#' , checkName value ];
		send: [ :checkName | self tasksForCheckNamed: checkName ];
		actionUpdateButton
]

{ #category : #ui }
GtRlChecksRunner >> gtRunInImageSuccessesFor: aView [
	<gtView>

	^ aView list
		title: 'Run In-Image';
		priority: 31;
		items: [ self successfulUiResults ];
		actionUpdateButton
]

{ #category : #ui }
GtRlChecksRunner >> gtRunningJobsFor: aView [
	<gtView>

	^ aView list
		title: 'Running Jobs';
		priority: 40;
		items: [ jobs reject: #isFinished ];
		actionUpdateButton
]

{ #category : #views }
GtRlChecksRunner >> gtTextSummaryFor: aView [
	<gtView>
	^ aView forward
		title: 'Text summary';
		priority: 55;
		object: [ LeTextSnippet new string: self markdownSummary ];
		view: #gtLiveFor:
]

{ #category : #ui }
GtRlChecksRunner >> gtWorkerInImageSuccessesFor: aView [
	<gtView>

	^ aView list
		title: 'Worker In-Image';
		priority: 30;
		items: [ self successfulWorkerInImageResults ];
		actionUpdateButton
]

{ #category : #private }
GtRlChecksRunner >> inImageTaskCompleted: aTaskFinishedAnnouncement [

	retryStrategy inImageTaskCompleted: aTaskFinishedAnnouncement
]

{ #category : #accessing }
GtRlChecksRunner >> initialJob [

	^ jobs first
]

{ #category : #running }
GtRlChecksRunner >> initialJob: aGtRrChecksJob [
	self assert: jobs isEmpty description: 'Job already submitted'.
	self retryFailingExamples
		ifTrue: [ aGtRrChecksJob tasks
				do: [ :task | task isExamplesTask ifTrue: [ task retryFailingExamples: true ] ] ].
	retryStrategy configureInitialJob: aGtRrChecksJob.
	self startInitialJob: aGtRrChecksJob
]

{ #category : #private }
GtRlChecksRunner >> initialJobTaskCompleted: aTaskCompletedAnnouncement [

	retryStrategy initialJobTaskCompleted: aTaskCompletedAnnouncement.
	"Log the activity to stdout for the CI tracker"

	Stdio stdout
		<< DateAndTime now asString;
		<< ' completed ';
		<< aTaskCompletedAnnouncement taskId asString;
		lf.
]

{ #category : #private }
GtRlChecksRunner >> initialJobTaskStarted: aTaskStartedAnnouncement [
	"Log the activity to stdout for the CI tracker"

	Stdio stdout
		<< DateAndTime now asString;
		<< ' started ';
		<< aTaskStartedAnnouncement taskId asString;
		lf.
]

{ #category : #initialization }
GtRlChecksRunner >> initialize [
	super initialize.
	sharedAccess := Mutex new.
	jobs := OrderedCollection new.
	taskResults := OrderedCollection new.
	checkResults := Dictionary new.
	checkFailures := Dictionary new.
	checkSkips := Dictionary new.
	workers := OrderedCollection new.
	stats := GtRlChecksRunnerStats new rlRunner: self.
	self retryStrategy: GtRlChecksRunnerRetryStrategy new
]

{ #category : #private }
GtRlChecksRunner >> jobCompleted: aJobCompletedAnnouncement [
	| allFinished |
	self critical: 
		[ allFinished := jobs last isFinished
			ifTrue: [ jobs allSatisfy: #isFinished ]
			ifFalse: [ false ].
		allFinished ifTrue: [ self finishUp ] ].
	stats notifyUpdate.
]

{ #category : #private }
GtRlChecksRunner >> logReferencesForTask: aTaskAnnouncement [
	^ self
		logReferencesForTask: aTaskAnnouncement
		worker: (self workerForTask: aTaskAnnouncement)
]

{ #category : #private }
GtRlChecksRunner >> logReferencesForTask: aTaskAnnouncement worker: aCheckWorker [
	| attributes paths isLocal startup manager index directory prefix |
	attributes := aTaskAnnouncement executionData workerAttributes.
	attributes ifNil: [ ^ #() ].
	paths := attributes at: #workerLogPaths ifAbsent: [ Dictionary new ].
	isLocal := (attributes at: #workerIpAddress ifAbsent: [ nil ]) = '127.0.0.1'.
	startup := workerRunner ifNotNil: [ workerRunner managerStartupAndShutdown ].
	(startup isKindOf: GtRrLocalManagerStartupAndShutdown)
		ifTrue: [ manager := startup workerManager.
			index := attributes at: #gtRrWorkerIndex ifAbsent: [ nil ].
			directory := attributes at: #workingDirectory ifAbsent: [ nil ].
			(manager notNil
				and: [ index notNil
						and: [ directory = manager settings workingDirectory resolve fullName ] ])
				ifTrue: [ isLocal := true.
					prefix := (directory asFileReference / 'workerLogs'
							/ (manager logPrefix , '.' , index)) fullName.
					paths := paths copy.
					paths at: #stdouterr put: (manager logFileForIndex: index) fullName.
					paths at: #beacon ifAbsentPut: [ prefix , '.beacon.log' ].
					paths at: #PharoDebug ifAbsentPut: [ prefix , '.PharoDebug.log' ] ] ].
	^ paths associations
		collect: [ :entry | 
			GtRlCheckLogReference new
				kind: entry key;
				path: entry value;
				worker: aCheckWorker;
				local: isLocal;
				yourself ]
]

{ #category : #reporting }
GtRlChecksRunner >> markdownSummary [
	| notRun runCount writeProblems |
	notRun := jobs isEmpty ifTrue: [ #() ] ifFalse: [ self notFinished ].
	runCount := stats workerPassed + stats inImagePassed + stats uiProcessPassed
			+ stats failure + stats errorCount + stats warning.
	writeProblems := [ :results :heading :stream | 
		stream
			nextPutAll: '## ';
			nextPutAll: heading;
			cr;
			cr.
		results isEmpty
			ifTrue: [ stream
					nextPutAll: 'None.';
					cr ]
			ifFalse: [ results
					do: [ :each | 
						| name message |
						name := each checkName.
						message := each exceptionMessageText.
						stream
							nextPutAll: '- `';
							nextPutAll: name key asString;
							nextPutAll: '>>#';
							nextPutAll: name value asString;
							nextPutAll: '` — ';
							nextPutAll: (message
									ifNil: [ 'No exception message.' ]
									ifNotNil: [ message isEmpty
											ifTrue: [ 'No exception message.' ]
											ifFalse: [ message lines first ] ]);
							cr ] ].
		stream cr ].
	^ String
		streamContents: [ :stream | 
			stream
				nextPutAll: '# Checks summary';
				cr;
				cr.
			stream
				nextPutAll: '- Started: ';
				nextPutAll: (stats startTime
						ifNil: [ 'Not started' ]
						ifNotNil: [ stats startTime printString ]);
				cr.
			stream
				nextPutAll: '- Finished: ';
				nextPutAll: (stats endTime
						ifNil: [ 'Still running' ]
						ifNotNil: [ stats endTime printString ]);
				cr.
			stream
				nextPutAll: '- Examples run: ';
				print: runCount;
				cr.
			stream
				nextPutAll: '- Failed: ';
				print: stats failure;
				cr.
			stream
				nextPutAll: '- Errored: ';
				print: stats errorCount;
				cr.
			stream
				nextPutAll: '- Skipped: ';
				print: stats skipped;
				cr.
			stream
				nextPutAll: '- Warning: ';
				print: stats warning;
				cr.
			stream
				nextPutAll: '- Not run: ';
				print: notRun size;
				cr;
				cr.
			writeProblems
				value: self failureResults
				value: 'Failed examples'
				value: stream.
			writeProblems
				value: self errorResults
				value: 'Errored examples'
				value: stream.
			stream
				nextPutAll: '## Not run examples';
				cr;
				cr.
			notRun isEmpty
				ifTrue: [ stream
						nextPutAll: 'None.';
						cr ]
				ifFalse: [ notRun
						do: [ :name | 
							stream
								nextPutAll: '- `';
								nextPutAll: name key asString;
								nextPutAll: '>>#';
								nextPutAll: name value asString;
								nextPutAll: '` — No result recorded.';
								cr ] ] ]
]

{ #category : #private }
GtRlChecksRunner >> newLogBasename [

	^ String streamContents: [ :stream | 
			stream
				<< 'rlChecksRunner-';
				<< Date today yyyymmdd;
				<< '-';
				<< Time now hhmm24;
				<< '.log' ].
]

{ #category : #private }
GtRlChecksRunner >> newWorkerWithAttributes: aDictionary [
	^ workers
		add: (GtRlCheckWorker new
				runner: self;
				workerAttributes: aDictionary copy;
				yourself)
]

{ #category : #accessing }
GtRlChecksRunner >> notFinished [
	| checkNames |

	checkNames := self checkNames asSet.
	jobs do: [ :job |
		job results do: [ :task | 
			(task result ifNil: [ #() ]) do: [ :pharoLinkResult | 
				checkNames remove: pharoLinkResult checkName ifAbsent: [] ] ] ].
	^ checkNames
]

{ #category : #accessing }
GtRlChecksRunner >> notFinishedCount [

	^ self notFinished size
]

{ #category : #running }
GtRlChecksRunner >> preCommitExamples [
	"Run the dedicated release branch examples, 
	minus checks that are known to fail in this environment,
	but should still pass in the CI."

	^ self startChecksFactory: GtRrChecksFactory new
			configuring: self class preCommitExamplesFactory.
]

{ #category : #running }
GtRlChecksRunner >> prepareChecksFactory: aGtRrChecksFactory [
	"Group the factory's regular tasks with this runner's scheduling times."

	aGtRrChecksFactory schedulingTimes: self schedulingTimes.
	aGtRrChecksFactory groupTasksByTime
]

{ #category : #private }
GtRlChecksRunner >> queueInImage: anAssociation timeout: taskTimeout [
	| task job |

	task := GtRrExplicitExampleTask exampleNames: { anAssociation }.
	task taskTimeout: taskTimeout.
	job := task asJob.
	job name: 'In-image job'.
	job
		when: GtRrTaskCompletedAnnouncement
		send: #inImageTaskCompleted:
		to: self.
	job
		when: GtRrTaskFailedAnnouncement
		send: #inImageTaskCompleted:
		to: self.
	job
		when: GtRrJobCompletedAnnouncement
		send: #jobCompleted:
		to: self.
	self critical:
		[ jobs add: (inImageRunner submitJob: job) ].
]

{ #category : #accessing }
GtRlChecksRunner >> resultsForClassNames: aCollection [
	^ self
		critical: [ (self checkNames select: [ :name | aCollection includes: name key ])
				collect: [ :name | self checkResultNamed: name ] ]
]

{ #category : #accessing }
GtRlChecksRunner >> resultsForClasses: aCollection [

	^ self resultsForClassNames: (aCollection collect: #name)
]

{ #category : #accessing }
GtRlChecksRunner >> retriedCheckNames [
	| runnerJobs checkNames |
	runnerJobs := self critical: [ jobs copy ].
	checkNames := OrderedCollection new.
	runnerJobs
		withIndexDo: [ :job :index | 
			| retryTasks |
			"Worker retries are recorded in the initial job's results.
		Subsequent jobs are retries submitted by the checks runner."
			retryTasks := index = 1
					ifTrue: [ job results copy select: #isRetry ]
					ifFalse: [ job tasks ].
			retryTasks do: [ :task | checkNames addAll: task checkNames ] ].
	^ checkNames removeDuplicates
]

{ #category : #accessing }
GtRlChecksRunner >> retryFailingExamples [
	^ retryFailingExamples == true
]

{ #category : #accessing }
GtRlChecksRunner >> retryFailingExamples: aBoolean [
	"Opt in to retrying failed examples in the headless workers."

	retryFailingExamples := aBoolean
]

{ #category : #accessing }
GtRlChecksRunner >> retryStrategy [
	^ retryStrategy
]

{ #category : #accessing }
GtRlChecksRunner >> retryStrategy: aGtRlChecksRunnerRetryStrategy [

	retryStrategy := aGtRlChecksRunnerRetryStrategy.
	retryStrategy rlRunner: self.
]

{ #category : #accessing }
GtRlChecksRunner >> runInImageTasks [

	^ self completedTasks select: [ :task |
		task workerAttributes
			ifNil: [ false ]
			ifNotNil: [ :attrs |
				attrs
					at: #runInImage
					ifAbsent: [ false ] ] ]
]

{ #category : #private }
GtRlChecksRunner >> runUiProcessFailures: aTaskFinishedAnnouncement [ 

	[ self critical:
		[ | task |
		"Ensure we have the task, and not its context"
		task := aTaskFinishedAnnouncement task task.
		task result do: [ :result | 
			(result isSuccess or: [ result isSkipped ]) ifFalse:
				[ | newTask job |
				newTask := task copy.
				job := newTask asJob.
				job 
					taskTimeout: jobs first taskTimeout;
					name: 'UI job'.
				jobs add: job.
				job
					when: GtRrTaskCompletedAnnouncement
					send: #uiProcessTaskCompleted:
					to: self.
				job
					when: GtRrTaskFailedAnnouncement
					send: #uiProcessTaskCompleted:
					to: self.
				job
					when: GtRrJobCompletedAnnouncement
					send: #jobCompleted:
					to: self.
				enqueueSubmitCount := enqueueSubmitCount + 1.
				BlTaskAction
					enqueueElement: (GtWorld defaultWorld)
					action: [
						enqueueRunCount := enqueueRunCount + 1.
						Stdio stdout
							<< 'run in UI process starting: ';
							<< task checkNames asString;
							<< ' (';
							<< enqueueRunCount asString;
							<< ')';
							lf; flush.
						[ job runInImage ] ensure: 
							[ EpMonitor current enable ].
						Stdio stdout
							<< 'run in UI process completed';
							lf.
						 ] ] ] ] ]
	forkNamed: self class name asString, ' runTaskFailures'.
]

{ #category : #private }
GtRlChecksRunner >> schedulingTimes [
	| timesFile |

	times ifNotNil: [ ^ times ].
	timesFile := self schedulingTimesFile.
	times := GtRrCheckSchedulingTimes loadFromFileWithFallback: timesFile.
	^ times
]

{ #category : #private }
GtRlChecksRunner >> schedulingTimesFile [
	"Answer the file used to store scheduling (check) times"
	| timesOrigin timesDir |

	"Different platforms support a different subset of the known origins.
	Find one that is available, and will be the same across images (on that platform)."
	timesOrigin := #(userData preferences imageDirectory) detect:[ :origin |
		(FileLocator supportedOrigins includes: origin) and:
		[ (FileLocator origin: origin) isDirectory ] ].
	timesDir := (FileLocator origin: timesOrigin) / 'Gt'.
	timesDir ensureCreateDirectory.
	^ timesDir / 'GtRrCheckSchedulingTimes.json'.
]

{ #category : #initialization }
GtRlChecksRunner >> startChecksFactory: aGtRrChecksFactory [
	"Group the supplied factory using this runner's scheduling times, then run it."

	^ self
		startChecksFactory: aGtRrChecksFactory
		configuring: [ :factory :runner | runner prepareChecksFactory: factory ]
]

{ #category : #running }
GtRlChecksRunner >> startChecksFactory: aGtRrChecksFactory configuring: aBlock [
	"Configure the factory before creating and submitting its job.
	The block receives the factory and this runner."

	| initialJob |
	initialisationProcess := [ aBlock value: aGtRrChecksFactory value: self.
		initialJob := aGtRrChecksFactory job.
		initialJob taskTimeout: self defaultTaskTimeout.
		self initialJob: initialJob ]
			forkNamed: 'GtRlChecksRunner generate initialJob'
]

{ #category : #private }
GtRlChecksRunner >> startInitialJob: aGtRrChecksJob [

	enqueueSubmitCount := 0.
	enqueueRunCount := 0.
	self startRunners.
	aGtRrChecksJob name: 'Initial Job'.
	self critical:
		[ stats 
			state: #running;
			total: aGtRrChecksJob numberOfChecks.
		aGtRrChecksJob
			when: GtRrTaskStartedAnnouncement
			send: #initialJobTaskStarted:
			to: self.
		aGtRrChecksJob
			when: GtRrTaskCompletedAnnouncement
			send: #initialJobTaskCompleted:
			to: self.
		aGtRrChecksJob
			when: GtRrTaskFailedAnnouncement
			send: #initialJobTaskCompleted:
			to: self.
		aGtRrChecksJob
			when: GtRrJobCompletedAnnouncement
			send: #jobCompleted:
			to: self.
		jobs add: (workerRunner submitJob: aGtRrChecksJob).
		stats startTime: DateAndTime now. ].
]

{ #category : #initialization }
GtRlChecksRunner >> startJob: aGtRrChecksJob [
	"Run the examples in the supplied factory.
	Checks are start either by calling this method or startChecksFactory:"

	initialisationProcess := [
		aGtRrChecksJob taskTimeout: self defaultTaskTimeout.
		self initialJob: aGtRrChecksJob ] forkNamed: 'GtRlChecksRunner startJob:'.
]

{ #category : #private }
GtRlChecksRunner >> startRunners [
	"Start the headless and in-image runners and workers"
	| manager |
	
	self workerRunner 
		startLogging;
		moveLoggingTo: self newLogBasename;
		start.
	self schedulingTimes remoteRunner: workerRunner.

	inImageRunner := GtRemoteRunner new.
	inImageRunner port: #none.
	manager := inImageRunner managerStartupAndShutdown.
	inImageRunner start.
	manager startInImageWorker.
]

{ #category : #private }
GtRlChecksRunner >> stats [
	^ stats
]

{ #category : #serializing }
GtRlChecksRunner >> stonToFile: aFileReference [
	^ aFileReference
		writeStreamDo: [ :stream | 
			(GtRlChecksRunnerStonWriter on: stream)
				prettyPrint: false;
				nextPut: self ]
]

{ #category : #control }
GtRlChecksRunner >> stopRunners [

	workerRunner ifNotNil:
		[ workerRunner stop ].
	inImageRunner ifNotNil:
		[ inImageRunner stop ].
]

{ #category : #private }
GtRlChecksRunner >> storeCheckFailure: result [
	self
		critical: [ (result isSuccess or: [ result isSkipped ])
				ifTrue: [ checkFailures removeKey: result checkName ifAbsent: [  ] ]
				ifFalse: [ (checkFailures at: result checkName ifAbsentPut: [ OrderedCollection new ])
						add: result ] ]
]

{ #category : #private }
GtRlChecksRunner >> storeCheckResult: result [
	self storeCheckResult: result task: nil
]

{ #category : #private }
GtRlChecksRunner >> storeCheckResult: result task: aTaskAnnouncement [
	self
		critical: [ self
				addAnnouncement: result
				task: aTaskAnnouncement
				to: (self checkResultNamed: result checkName) ]
]

{ #category : #private }
GtRlChecksRunner >> storeTaskResults: aTaskFinishedAnnouncement [
	self
		critical: [ self addTaskResult: aTaskFinishedAnnouncement.
			(aTaskFinishedAnnouncement taskResult ifNil: [ #() ])
				do: [ :result | self storeCheckResult: result task: aTaskFinishedAnnouncement ] ]
]

{ #category : #private }
GtRlChecksRunner >> submitInImageRetries: aTaskFinishedAnnouncement [
	self
		submitInImageRetries: (retryStrategy finalWorkerResultsFor: aTaskFinishedAnnouncement)
		timeout: aTaskFinishedAnnouncement task taskTimeout
]

{ #category : #private }
GtRlChecksRunner >> submitInImageRetries: results timeout: taskTimeout [
	self
		critical: [ results
				do: [ :result | 
					(result isSuccess or: [ result isSkipped ])
						ifFalse: [ self queueInImage: result checkName timeout: taskTimeout ] ] ]
]

{ #category : #accessing }
GtRlChecksRunner >> successfulUiResults [

	^ self successfulUiTasks flatCollect: [ :task |
		task result select: #isSuccess ]
]

{ #category : #accessing }
GtRlChecksRunner >> successfulUiTasks [

	^ self runInImageTasks select: [ :task |
		task hasResult and: [ task result anySatisfy: #isSuccess ] ]
]

{ #category : #accessing }
GtRlChecksRunner >> successfulWorkerInImageResults [

	^ self successfulWorkerInImageTasks flatCollect: [ :task |
		task result select: #isSuccess ]
]

{ #category : #accessing }
GtRlChecksRunner >> successfulWorkerInImageTasks [

	^ self workerInImageTasks select: [ :task |
		task hasResult and: [ task result anySatisfy: #isSuccess ] ]
]

{ #category : #accessing }
GtRlChecksRunner >> tasksForCheckNamed: aCheckName [
	| runnerJobs |
	runnerJobs := self critical: [ jobs copy ].
	^ runnerJobs
		flatCollect: [ :job | job results copy select: [ :task | task checkNames includes: aCheckName ] ]
]

{ #category : #private }
GtRlChecksRunner >> uiProcessTaskCompleted: aTaskFinishedAnnouncement [

	retryStrategy uiProcessTaskCompleted: aTaskFinishedAnnouncement
]

{ #category : #private }
GtRlChecksRunner >> updateSchedulingTimes [

	times ifNotNil:
		[ times saveToFile: self schedulingTimesFile ]
]

{ #category : #accessing }
GtRlChecksRunner >> useArtifactsDirectory: aDirectory [
	artifactsDirectory := aDirectory ifNotNil: [ aDirectory asFileReference ].
	self critical: [ workers do: [ :each | each runner: self ] ]
]

{ #category : #private }
GtRlChecksRunner >> workerForTask: aTaskAnnouncement [
	aTaskAnnouncement ifNil: [ ^ nil ].
	^ self workerWithAttributes: aTaskAnnouncement executionData workerAttributes
]

{ #category : #accessing }
GtRlChecksRunner >> workerInImageTasks [

	^ self completedTasks select: [ :task |
		task workerAttributes 
			ifNil: [ false ]
			ifNotNil: [ :attrs |
				attrs
					at: #workerInImage
					ifAbsent: [ false ] ] ]
]

{ #category : #private }
GtRlChecksRunner >> workerRunner [
	"Answer the workerRunner with default configuration"

	workerRunner ifNotNil: [ ^ workerRunner ].

	"Headless workers sync changes, but not ongoing code sync"
	workerRunner := GtRemoteRunner new.
	workerRunner
		managerStartupAndShutdown: GtRrLocalManagerStartupAndShutdown new;
		taskTimeout: self defaultTaskTimeout;
		workerTimeout: self defaultTaskTimeout + 2 minutes;
		startLogging.
	workerRunner managerStartupAndShutdown workerManager
		autoRestart: false;
		addVmArguments: #('--print-stack-on-signals').

	^ workerRunner.
]

{ #category : #private }
GtRlChecksRunner >> workerSources [
	^ workerSources ifNil: [ workerSources := IdentityDictionary new ]
]

{ #category : #private }
GtRlChecksRunner >> workerWithAttributes: aDictionary [
	"Workers without an id are shared by the identity of their attributes, as in-image runs reuse one dictionary for all the tasks of a job. That index is not serialized, so after reading such workers are not shared with new tasks."

	aDictionary ifNil: [ ^ nil ].
	^ self
		critical: [ (aDictionary at: #id ifAbsent: [ nil ])
				ifNil: [ self workerSources
						at: aDictionary
						ifAbsentPut: [ self newWorkerWithAttributes: aDictionary ] ]
				ifNotNil: [ :anId | 
					workers
						detect: [ :each | each id = anId ]
						ifNone: [ self newWorkerWithAttributes: aDictionary ] ] ]
]

{ #category : #accessing }
GtRlChecksRunner >> workers [
	^ self critical: [ workers copy ]
]
