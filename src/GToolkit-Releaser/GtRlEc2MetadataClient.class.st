"
A one-shot Zinc client for direct, bodyless EC2 instance metadata requests.
"
Class {
	#name : #GtRlEc2MetadataClient,
	#superclass : #ZnClient,
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #'instance creation' }
GtRlEc2MetadataClient class >> forRequest: aRequest [
	^ self new
		request: aRequest;
		timeout: 2;
		numberOfRetries: 0;
		dontFollowRedirects;
		beOneShot;
		loggingOff;
		yourself
]

{ #category : #accessing }
GtRlEc2MetadataClient >> close [
	"Graceful stream shutdown can wait for the peer after the metadata deadline."

	| stream |
	stream := connection.
	connection := nil.
	lastUsed := nil.
	stream ifNotNil: [ stream socket destroy ]
]

{ #category : #accessing }
GtRlEc2MetadataClient >> fetchResponse [
	self
		reader: [ :stream | self readMetadataResponseFrom: stream ifInvalid: [ ^ nil ] ].
	^ [ ZnConnectionTimeout
		value: self timeout
		during: [ [ self execute.
			self response ] ensure: [ self close ] ] ]
		valueWithin: 3 seconds
		onTimeout: [ ConnectionTimedOut signal ]
]

{ #category : #private }
GtRlEc2MetadataClient >> newConnectionTo: aUrl [
	| address socket |
	address := NetNameResolver addressForName: aUrl host timeout: self timeout.
	address ifNil: [ ^ NameLookupFailure signalFor: aUrl host ].
	socket := Socket tcpCreateIfFail: [ ^ NoNetworkError signal ].
	[ socket
		connectTo: address
		port: aUrl portOrDefault
		waitForConnectionFor: self timeout.
	connection := ZnNetworkingUtils socketStreamOn: socket ]
		ensure: [ connection ifNil: [ socket destroy ] ]
]

{ #category : #private }
GtRlEc2MetadataClient >> readMetadataResponseFrom: aStream ifInvalid: invalidBlock [
	| parsed declaredLength reader hasFixedLength entity |
	[ parsed := ZnResponse readHeaderFrom: aStream.
	(parsed isSuccess not or: [ parsed isNoContent ]) ifTrue: [ ^ parsed ].
	declaredLength := parsed contentLength.
	(declaredLength isNotNil and: [ declaredLength < 0 ])
		ifTrue: [ ^ invalidBlock value ].
	reader := (parsed entityReaderOn: aStream) binary.
	hasFixedLength := declaredLength isNotNil
			and: [ reader isChunked not and: [ reader isIdentityEncoded ] ].
	entity := reader readEntity ]
		on: Error
		do: [ :exception | 
			(ZnParseError , ZnCharacterEncodingError , ZnEntityTooLarge handles: exception)
				ifTrue: [ ^ invalidBlock value ].
			(exception class = Error
				and: [ #('Illegal HTTP Content Length' 'Multiple, different Content-Length headers are not allowed' 'Not a GZipped stream' 'Bad compression method' 'Cannot decompress encrypted stream' 'Cannot decompress stream with unknown flags')
						includes: exception messageText ]) ifTrue: [ ^ invalidBlock value ].
			exception pass ].
	hasFixedLength
		ifTrue: [ (entity ifNil: [ 0 ] ifNotNil: [ entity contentLength ]) = declaredLength
				ifFalse: [ ^ invalidBlock value ] ].
	parsed entity: entity.
	^ parsed
]

{ #category : #private }
GtRlEc2MetadataClient >> receiveCookies [
	^ self
]

{ #category : #private }
GtRlEc2MetadataClient >> writeRequest [
	self writeRequestOn: connection.
	connection flush
]

{ #category : #private }
GtRlEc2MetadataClient >> writeRequestOn: aStream [
	"Use origin form even when Zinc is configured to proxy the metadata address."

	| stream |
	stream := ZnBivalentWriteStream on: aStream.
	request requestLine printMethodAndUriOn: stream.
	stream
		space;
		nextPutAll: request requestLine version;
		nextPutAll: String crlf.
	request headers writeOn: stream.
	stream nextPutAll: String crlf
]
