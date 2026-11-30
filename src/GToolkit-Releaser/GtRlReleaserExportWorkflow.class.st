"
I execute all release actions for a given release.

I exist to provide an API for inspecting and executing release actions. My main methods for accessing release actions are:
- {{gtMethod:GtRlReleaserExportWorkflow>>#releaseActions}}: Returns the complete list of release actions;
- {{gtMethod:GtRlReleaserExportWorkflow>>#releaseCreationActions}}: Returns only the actions executed to create the release;
- {{gtMethod:GtRlReleaserExportWorkflow>>#releasePostCreationActions}}: Returns the actions that should be executed after the release has been completed.

My main API method for executing release actions is {{gtMethod:GtRlReleaserExportWorkflow>>#executeReleaseActions}}.
I rely on the order attribute of release actions to determing the order in which to execute them. 


"
Class {
	#name : #GtRlReleaserExportWorkflow,
	#superclass : #Object,
	#instVars : [
		'rootProjectRelease',
		'releaseActions'
	],
	#category : #'GToolkit-Releaser'
}

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> attemtToFixDirtyPackagesFor: repo [
	"Aim to only recalculate the dirty flag for packages that are marked as dirty.
	We skip packages that are not marked as dirty."

	| icebergRepository diff dirtyPackages |
	icebergRepository := repo.
	icebergRepository isModified ifFalse: [ 
		"If the repository is not marked as modified no action is needed here"
		^ self ]. 

	"We compite the diff but only recalculate the status for dirty packages"
	diff := IceDiff new
		sourceVersion: icebergRepository workingCopy;
		targetVersion: icebergRepository workingCopy referenceCommit;
		buildFull.

	dirtyPackages:= icebergRepository loadedPackages 
		select: [ :each | each isDirty ].
	dirtyPackages do: [ :each |
		each beDirty: (diff includesPackageNamed: each name) ].
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> buildGToolkitRelease [
	^ self buildGToolkitReleaseWithConfiguration: GtRlReleaserExportWorkflow gtoolkitReleaseConfiguration
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> buildGToolkitRelease: version [
	| releaseConfiguration |
	
	releaseConfiguration := GtRlReleaserExportWorkflow gtoolkitReleaseConfiguration.
	releaseConfiguration enforcedVersion: version.
	releaseConfiguration forceNewRelease.
	^ self buildGToolkitReleaseWithConfiguration: releaseConfiguration
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> buildGToolkitReleaseWithConfiguration: aReleaseConfiguration [
	| workflow |

	aReleaseConfiguration emit.
	workflow := GtRlReleaserExportWorkflow 
		forBaseline: BaselineOfGToolkitForPharo9 
		fromRepository: 'github://feenkcom/gtoolkit:main/src'
		withConfiguration: aReleaseConfiguration.
	^ workflow
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> buildGToolkitReleaseWithVersionComputation: aVersionComputation [
	| releaseConfiguration |
	
	releaseConfiguration := GtRlReleaserExportWorkflow gtoolkitReleaseConfiguration.
	releaseConfiguration defaultVersionComputation: aVersionComputation.
	^ self buildGToolkitReleaseWithConfiguration: releaseConfiguration
]

{ #category : #'instance creation' }
GtRlReleaserExportWorkflow class >> forBaseline: aBaselineClass fromRepository: aRepositoryUrl withConfiguration: aReleaseConfiguration [
	| projectBuilder releaseBuilder project release |
	projectBuilder := GtRlDependenciesModelBuilder new.
	project := projectBuilder 
		buildProjectFromBaselineClass: aBaselineClass
		withRepositoryDescription: aRepositoryUrl.

	releaseBuilder := GtRlReleaseBuilder new
		configuration: aReleaseConfiguration. 
	release := releaseBuilder buildReleaseForProject: project.
	^ self new
		rootProjectRelease: release
]

{ #category : #'instance creation' }
GtRlReleaserExportWorkflow class >> forProject: aProject withConfiguration: aReleaseConfiguration [
	| releaseBuilder release |
	releaseBuilder := GtRlReleaseBuilder new
		configuration: aReleaseConfiguration. 
	release := releaseBuilder buildReleaseForProject: aProject.
	^ self new
		rootProjectRelease: release
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> gtoolkitReleaseConfiguration [
	<gtExample>
	
	^ GtRlReleaseConfiguration new
	defaultVersionNumber: (GtRlSemanticVersionNumber major:0 minor: 6 patch: 0);
	defaultReleaseBranchName: 'release';
	defaultVersionComputation: GtRlPatchVersionComputation new;	
	"setReleaseStrategyOfType: GtRlLeafProjectReleaseStrategy forProjecs: {
		'github://feenkcom/gtoolkit-releaser/src' };"
	setReleaseStrategyOfType: GtRlHeadCommitReleaseStrategy forProjecs: {
		'github://feenkcom/petitparser2'.
		'github://j-brant/RBFormatter/src'.
		'github://j-brant/SmaCC/src'.
		'github://pharo-contributions/OrderPreservingDictionary/src'.
		'github://feenkcom/pharo-unicode/src'.
		'github://feenkcom/taskit'.
		'github://pharo-contributions/BitmapCharacterSet/src'.
		'github://pharo-contributions/CollectionExtensions/src'.
		'github://feenkcom/RemoteServiceReplication/src'.
		'github://svenvc/NeoJSON/repository'.
		'github://svenvc/ztimestamp/repository'.
	};
	setReleaseStrategyOfType: GtRlBaselineTagReleaseStrategy forProjecs: {
		'github://pharo-contributions/FFICHeaderExtractor/repository'.
		'github://msgpack/msgpack-smalltalk/repository'.
		'github://juliendelplanque/Python3Generator/src'.
		'github://feenkcom/mustache/repository'.
		'github://feenkcom/Containers-PropertyEnvironment'.
		'github://feenkcom/pillar/src'.
		'github://feenkcom/Chrysal/src'.
		'github://gemtalk/PharoGemStoneFFI/src'
	}
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> performDryRunGToolkitRelease [
	| workflow |
	workflow := self buildGToolkitRelease.
	^ workflow releaseCreationActions execute.
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> performGToolkitRelease [
	| workflow |
	workflow := self buildGToolkitRelease.
	workflow executeReleaseActions.
	^ workflow
]

{ #category : #releasing }
GtRlReleaserExportWorkflow class >> switchAllRepositoriesBackToMasterBranch [
	((IceRepository registry select: [ :repo | (LGitRepository on: repo location) 
		repositoryReference isNotNil ]) 
			select: [ :repo | repo head name = 'release' ]) 
				do: [ :repo | repo checkoutBranch: 'master' ].

	((IceRepository registry select: [ :repo | (LGitRepository on: repo location) 
		repositoryReference isNotNil ]) 
			select: [ :repo | repo head name = 'master' ]) do: [ :repo | repo branch hasUpstream ifTrue: [self attemtToFixDirtyPackagesFor: repo. repo isModified ifFalse:[repo pull] ]].
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> collectNewCommits [
	"Answer a {{gtClass:GtRlNewCommits}} for every repository of the release, in release order."

	^ (GtRlReleaseUpdateWorkflow new
		repositoriesInReleaseOrderFor: self rootProjectRelease repositoryRelease)
		collect: [ :repo | repo releaseStrategy findNewCommits ]
		thenSelect: [ :each | each notNil ]
]

{ #category : #actions }
GtRlReleaserExportWorkflow >> executeReleaseActions [
	self releaseCreationActions execute.
	self releasePostCreationActions execute.
	^ self
	
]

{ #category : #ui }
GtRlReleaserExportWorkflow >> gtProjectMapFor: aView [
	<gtView>
	^ self rootProjectRelease 
		ifNil: [ aView ]
		ifNotNil: [ :aRepository | 
			rootProjectRelease gtProjectMapFor: aView ]
]

{ #category : #ui }
GtRlReleaserExportWorkflow >> gtRepoMapFor: aView [
	<gtView>
	^ self rootProjectRelease 
		ifNil: [ aView ]
		ifNotNil: [ :aRepository | 
			rootProjectRelease repositoryRelease gtRepoMapFor: aView ]
]

{ #category : #ui }
GtRlReleaserExportWorkflow >> gtRepositoryReleasesListFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Releases' translated;
		items: [ self repositoriesReleasesInReleaseOrder ];
		column: 'Repository' text: [ :aRepositoryRelease | 
			aRepositoryRelease decorateText: aRepositoryRelease repository id ];
		column: 'Version' text: [ :aRepositoryRelease | 
			aRepositoryRelease decorateText: aRepositoryRelease version description ];
		column: 'Release strategy' text: [ :aRepositoryRelease | 
			aRepositoryRelease decorateText: aRepositoryRelease releaseStrategy description ]
]

{ #category : #ui }
GtRlReleaserExportWorkflow >> gtViewPostCreationActionsFor: aView [
	<gtView>
	^ (self releasePostCreationActions gtReleaseActionsFor: aView)
		title: 'Post actions' translated;
		priority: 55
]

{ #category : #ui }
GtRlReleaserExportWorkflow >> gtViewReleaseCreationActionsFor: aView [
	<gtView>
	^ (self releaseCreationActions gtReleaseActionsFor: aView)
		title: 'Creation actions' translated;
		priority: 50
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> newCommitsJsonStringFor: aCollectionOfNewCommits [
	"Answer the JSON of the new commits of all repositories, in release order."

	^ NeoJSONWriter
		toStringPretty: (Dictionary new
				at: 'version' put: 1;
				at: 'commits'
					put: (aCollectionOfNewCommits flatCollect: [ :each | each asJsonObjects ]) asArray;
				yourself)
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> printNewCommitsToFile [
	"Write the new commits of all repositories to newcommits<index>.txt files for Slack and to newcommits.json for tools."

	| newCommits directory |
	newCommits := self collectNewCommits.
	directory := FileSystem disk workingDirectory.
	self printNewCommitsToJsonFile: newCommits in: directory.
	self printNewCommitsToTextFiles: newCommits in: directory
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> printNewCommitsToJsonFile: aCollectionOfNewCommits [
	^ self
		printNewCommitsToJsonFile: aCollectionOfNewCommits
		in: FileSystem disk workingDirectory
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> printNewCommitsToJsonFile: aCollectionOfNewCommits in: aDirectory [
	"Write newcommits.json to the directory. The file is written even without new commits, so that a missing file means that the commits were not computed."

	| file |
	file := aDirectory / 'newcommits.json'.
	file ensureDelete.
	file
		writeStreamDo: [ :stream | stream nextPutAll: (self newCommitsJsonStringFor: aCollectionOfNewCommits) ].
	^ file
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> printNewCommitsToTextFiles: newCommits in: aDirectory [
	"Write newcommits<index>.txt files, each with at most 11 commits, so that they fit a Slack message. Nothing is written without new commits."

	| flattenedCommits writeStream i commitCounter fileCommitCounter |
	commitCounter := 0.
	fileCommitCounter := 0.
	i := 0.
	flattenedCommits := (newCommits flatCollect: [ :each | each newCommits ])
			asOrderedCollection.
	flattenedCommits isEmpty ifTrue: [ ^ #() ].
	writeStream := (aDirectory / ('newcommits' , i asString , '.txt')) writeStream.
	newCommits
		do: [ :aGtRlNewCommits | 
			aGtRlNewCommits newCommits
				do: [ :c | 
					writeStream nextPutAll: aGtRlNewCommits webUrl , '/commit/'.
					writeStream nextPutAll: (c id asString first: 6).
					writeStream nextPutAll: ' by '.
					writeStream nextPutAll: c author.
					writeStream nextPutAll: String lf.
					writeStream nextPutAll: c comment.
					writeStream nextPutAll: String lf.
					writeStream nextPutAll: String lf.
					writeStream flush.
					fileCommitCounter := fileCommitCounter + 1.
					commitCounter := commitCounter + 1.
					(fileCommitCounter > 10 and: [ commitCounter < flattenedCommits size ])
						ifTrue: [ fileCommitCounter := 0.
							i := i + 1.
							writeStream close.
							writeStream := (aDirectory / ('newcommits' , i asString , '.txt'))
									writeStream ] ] ].
	writeStream flush.
	writeStream close.
	^ (0 to: i)
		collect: [ :each | aDirectory / ('newcommits' , each asString , '.txt') ]
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> releaseActions [
	^ releaseActions
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> releaseCreationActions [
	^ self releaseActions reject: [ :action | action class = GtRlPushToOriginReleaseAction ]
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> releasePostCreationActions [
	^ self releaseActions select: [ :action | action class = GtRlPushToOriginReleaseAction ]
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> repositoriesReleasesInReleaseOrder [
	^ GtRlReleaseOrderTraversal new releaseOrderFor: self rootProjectRelease repositoryRelease
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> rootProjectRelease [
	^ rootProjectRelease
]

{ #category : #accessing }
GtRlReleaserExportWorkflow >> rootProjectRelease: aProjectRelease [
	rootProjectRelease := aProjectRelease.
	self updateReleaseActions.
]

{ #category : #private }
GtRlReleaserExportWorkflow >> updateReleaseActions [
	releaseActions := GtRlReleaseActionsGroup new.
	self rootProjectRelease repositoryRelease 
		withDeep: #childRepositoryReleases 
		do: [ :aRepositoryRelease |
			releaseActions addActions: aRepositoryRelease releaseActions.
			aRepositoryRelease projectReleases do: [ :aProjectRelease |
				 releaseActions addActions: aProjectRelease releaseActions ] ].
	releaseActions := releaseActions sortedByOrder.
]
