Class {
	#name : #GtRlCheckResult,
	#superclass : #Object,
	#instVars : [
		'checkName',
		'attempts'
	],
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #adding }
GtRlCheckResult >> addAnnouncement: anAnnouncement task: aTaskAnnouncement worker: aCheckWorker logs: logReferences [
	| attempt |
	attempt := GtRlCheckResultAttempt new
			announcement: anAnnouncement;
			worker: aCheckWorker;
			logs: logReferences;
			yourself.
	aTaskAnnouncement ifNotNil: [ attempt taskId: aTaskAnnouncement taskId ].
	attempts add: attempt.
	^ attempt
]

{ #category : #accessing }
GtRlCheckResult >> announcements [
	^ attempts collect: #announcement
]

{ #category : #accessing }
GtRlCheckResult >> attempts [
	^ attempts
]

{ #category : #accessing }
GtRlCheckResult >> checkName [
	^ checkName
]

{ #category : #accessing }
GtRlCheckResult >> checkName: anObject [
	checkName := anObject
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtAnnouncementsFor: aView [
	<gtView>
	^ aView list
		title: 'Results';
		priority: 10;
		question: 'What happened on each check attempt?';
		items: [ self announcements ]
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtLocalFilesFor: aView [
	<gtView>
	^ aView list
		title: 'Local files';
		priority: 10;
		question: 'Which worker log files can I inspect here?';
		items: [ self logs select: [ :log | log localFile notNil ] ];
		itemText: [ :log | log localFile gtDisplayString ];
		send: #inspectionTarget
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtLogsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Logs';
		priority: 30;
		question: 'Which logs belong to the check attempts?';
		items: [ self logs ];
		column: 'Kind' text: #kind;
		column: 'Path' text: #path;
		column: 'Available locally' text: [ :log | log localFile notNil ];
		send: #inspectionTarget
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtSignalsFor: aView [
	<gtView>
	(self localLogsOfKind: #beacon) ifEmpty: [ ^ aView empty ].
	^ aView columnedList
		title: 'Signals';
		priority: 50;
		question: 'Which Beacon signals were recorded for each check attempt?';
		items: [ self signalEntries ];
		column: 'Attempts' text: [ :entry | self labelsForAttempts: entry key ];
		column: 'Signal' text: [ :entry | entry value gtDisplayString ];
		send: #value
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtStackTracesFor: aView [
	<gtView>
	(self localLogsOfKind: #PharoDebug) ifEmpty: [ ^ aView empty ].
	^ aView columnedList
		title: 'Stack traces';
		priority: 60;
		question: 'Which PharoDebug stack traces were recorded for each check attempt?';
		items: [ self stackTraceEntries ];
		column: 'Attempts' text: [ :entry | self labelsForAttempts: entry key ];
		column: 'Stack trace' text: [ :entry | entry value description ];
		send: #value
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtStdoutFor: aView [
	<gtView>
	(self localLogsOfKind: #stdouterr) ifEmpty: [ ^ aView empty ].
	^ aView textEditor
		title: 'stdout';
		priority: 40;
		question: 'What did each check attempt write to stdout and stderr?';
		text: [ self stdoutContents ]
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtTestCaseFor: aView [
	<gtView>
	self announcements ifEmpty: [ ^ aView empty ].
	^ aView forward
		title: 'Test case';
		priority: 5;
		question: 'What is the source of the test case checked by this result?';
		object: [ self announcements first ];
		view: #gtTestCaseFor:
]

{ #category : #'gt - views' }
GtRlCheckResult >> gtWorkersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Workers';
		priority: 20;
		question: 'Which worker ran each attempt?';
		items: [ self attempts ];
		column: 'Task' text: #taskId;
		column: 'Worker' text: #workerId;
		send: #yourself
]

{ #category : #initialization }
GtRlCheckResult >> initialize [
	super initialize.
	attempts := OrderedCollection new
]

{ #category : #accessing }
GtRlCheckResult >> labelForAttempt: anAttempt [
	^ String
		streamContents: [ :stream | 
			stream
				nextPutAll: 'Attempt ';
				print: (attempts identityIndexOf: anAttempt).
			anAttempt taskId
				ifNotNil: [ :id | 
					stream
						nextPutAll: ' / task ';
						print: id ] ]
]

{ #category : #accessing }
GtRlCheckResult >> labelsForAttempts: aCollection [
	^ '; '
		join: (aCollection collect: [ :attempt | self labelForAttempt: attempt ])
]

{ #category : #accessing }
GtRlCheckResult >> localFiles [
	^ (self logs collect: #localFile) reject: #isNil
]

{ #category : #accessing }
GtRlCheckResult >> localLogFilesOfKind: aKind [
	| groups |
	groups := OrderedCollection new.
	(self localLogsOfKind: aKind)
		do: [ :entry | 
			| file group |
			file := entry value localFile.
			file
				ifNotNil: [ group := groups
							detect: [ :each | each value = file ]
							ifNone: [ | newGroup |
								newGroup := OrderedCollection new -> file.
								groups add: newGroup.
								newGroup ].
					(group key identityIncludes: entry key)
						ifFalse: [ group key add: entry key ] ] ].
	^ groups
]

{ #category : #accessing }
GtRlCheckResult >> localLogsOfKind: aKind [
	^ attempts
		flatCollect: [ :attempt | 
			(attempt logs
				select: [ :log | log kind asString = aKind asString and: [ log localFile notNil ] ])
				collect: [ :log | attempt -> log ] ]
]

{ #category : #accessing }
GtRlCheckResult >> logs [
	^ attempts flatCollect: #logs
]

{ #category : #printing }
GtRlCheckResult >> printOn: aStream [

	(attempts isNil or: [ attempts isEmpty ]) ifTrue:
		[ ^ super printOn: aStream ].
		
	attempts last announcement printOn: aStream.
]

{ #category : #accessing }
GtRlCheckResult >> signalEntries [
	^ (self localLogFilesOfKind: #beacon)
		flatCollect: [ :entry | 
			(GtBeaconJsonLogReader new filename: entry value) signals
				collect: [ :signal | entry key -> signal ] ]
]

{ #category : #accessing }
GtRlCheckResult >> stackTraceEntries [
	^ (self localLogFilesOfKind: #PharoDebug)
		flatCollect: [ :entry | 
			entry value size = 0
				ifTrue: [ #() ]
				ifFalse: [ (GtPharoDebugLogInspector new file: entry value) parseLogEntries
						collect: [ :trace | entry key -> trace ] ] ]
]

{ #category : #accessing }
GtRlCheckResult >> stdoutContents [
	^ String
		streamContents: [ :stream | 
			(self localLogFilesOfKind: #stdouterr)
				do: [ :entry | 
					stream
						nextPutAll: (self labelsForAttempts: entry key);
						cr;
						nextPutAll: entry value contentsUtf8Lossy;
						cr;
						cr ] ]
]

{ #category : #accessing }
GtRlCheckResult >> workerAttributes [
	^ attempts collect: #workerAttributes
]
