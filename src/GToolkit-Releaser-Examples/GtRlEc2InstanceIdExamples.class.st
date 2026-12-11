Class {
	#name : #GtRlEc2InstanceIdExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #examples }
GtRlEc2InstanceIdExamples >> blankInstanceId [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						ZnResponse ok: (ZnStringEntity text: '  ')}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 2.
	^ requests second
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> blankTokenSkipsInstanceIdRequest [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: Character tab asString)}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 1.
	^ requests first
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> completeFixedLengthResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulInstanceId second.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Type: text/plain' 'Content-Length: 4' '' 'body').
	self assert: response isNotNil.
	self assert: response contents equals: 'body' utf8Encoded.
	^ response
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> controlCharactersInTokenSkipInstanceIdRequest [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	{Character cr.
		Character lf.
		Character tab.
		Character null.
		Character delete.
		Character codePoint: 133}
		do: [ :character | 
			self
				assert: (self
						readInstanceIdFromResponses: {ZnResponse
									ok: (ZnStringEntity text: 'sample-token' , character asString , 'suffix')}
						recordingRequests: requests) isNil ].
	self
		assert: (requests collect: #method) asArray
		equals: #(PUT PUT PUT PUT PUT PUT).
	^ requests
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> directRequestConfiguration [
	<gtExample>
	| requests tokenRequest instanceIdRequest |
	requests := self successfulInstanceId.
	tokenRequest := self directRequestText: requests first.
	instanceIdRequest := self directRequestText: requests second.
	self
		assert: (tokenRequest beginsWith: 'PUT /latest/api/token HTTP/1.1' , String crlf).
	self
		assert: (instanceIdRequest
				beginsWith: 'GET /latest/meta-data/instance-id HTTP/1.1' , String crlf).
	self
		assert: (tokenRequest
				includesSubstring: 'X-aws-ec2-metadata-token-ttl-seconds: 60' , String crlf
				caseSensitive: false).
	self
		assert: (instanceIdRequest
				includesSubstring: 'X-aws-ec2-metadata-token: sample-token' , String crlf
				caseSensitive: false).
	^ {tokenRequest.
		instanceIdRequest}
]

{ #category : #private }
GtRlEc2InstanceIdExamples >> directRequestText: aRequest [
	| client requestText |
	client := GtRlEc2MetadataClient forRequest: aRequest.
	self assert: client timeout equals: 2.
	self assert: client isOneShot.
	self assert: client followRedirects not.
	self assert: client numberOfRetries equals: 0.
	client prepareRequest.
	requestText := String
			streamContents: [ :stream | client writeRequestOn: stream ].
	self
		assert: (requestText
				includesSubstring: 'Host: 169.254.169.254' , String crlf
				caseSensitive: false).
	self
		assert: (requestText includesSubstring: 'Proxy-Authorization:' caseSensitive: false) not.
	^ requestText
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> failedTokenSkipsInstanceIdRequest [
	<gtExample>
	| requests tokenResponse |
	requests := OrderedCollection new.
	tokenResponse := ZnResponse statusCode: 403.
	tokenResponse entity: (ZnStringEntity text: 'denied').
	self
		assert: (self readInstanceIdFromResponses: {tokenResponse} recordingRequests: requests)
				isNil.
	self assert: requests size equals: 1.
	^ requests first
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> instanceIdRequestRedirect [
	<gtExample>
	| requests redirection |
	requests := OrderedCollection new.
	redirection := ZnResponse redirect: 'http://example.test/'.
	redirection entity: (ZnStringEntity text: 'ignored-body').
	self
		assert: (self
				readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						redirection}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 2.
	^ requests second
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> instanceIdRequestTimeout [
	<gtExample>
	| requests reader |
	requests := OrderedCollection new.
	reader := GtRlEc2InstanceId
			withTransport: [ :request | 
				requests add: request.
				request method = #PUT
					ifTrue: [ ZnResponse ok: (ZnStringEntity text: 'sample-token') ]
					ifFalse: [ ConnectionTimedOut signal ] ].
	self assert: reader instanceId isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT GET).
	^ requests second
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> invalidInstanceIdResponses [
	<gtExample>
	| bodies requests |
	bodies := {'i-0123456789abcdef'.
			'i-0123456789abcdefg'.
			'i-0123456789abcdefc' , String lf.
			'i-0123456789ABCDEF0'.
			'ci-synthetic-host-01'}.
	requests := OrderedCollection new.
	bodies
		do: [ :body | 
			self
				assert: (self
						readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
								ZnResponse ok: (ZnStringEntity text: body)}
						recordingRequests: requests) isNil ].
	self assert: requests size equals: bodies size * 2.
	^ requests
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> invalidUtf8TokenSkipsInstanceIdRequest [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readInstanceIdFromResponses: {ZnResponse ok: (ZnByteArrayEntity bytes: #[255])}
				recordingRequests: requests) isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT).
	^ requests first
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> malformedMetadataResponse [
	<gtExample>
	| client invalidResponses |
	client := GtRlEc2MetadataClient forRequest: self successfulInstanceId second.
	invalidResponses := #(#('HTTP/1.1 invalid' '' '') #('HTTP/1.1 200 OK' 'Content-Length: junk' '' 'body') #('HTTP/1.1 200 OK' 'Content-Length: -1' '' 'body') #('HTTP/1.1 200 OK' 'Content-Length: 4' 'Content-Length: 8' '' 'body') #('HTTP/1.1 200 OK' 'Content-Encoding: gzip' '' 'body')).
	invalidResponses
		do: [ :lines | self assert: (self readMetadataResponseWith: client lines: lines) isNil ].
	^ invalidResponses
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> missingInstanceId [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						ZnResponse statusCode: 404}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 2.
	^ requests second
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> noUsableInstanceIdResponse [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						nil}
				recordingRequests: requests) isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT GET).
	^ requests second
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> oversizedMetadataResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulInstanceId second.
	client maximumEntitySize: 3.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Length: 4' '' 'body').
	self assert: response isNil.
	^ response
]

{ #category : #private }
GtRlEc2InstanceIdExamples >> readInstanceIdFromResponses: responses recordingRequests: requests [
	| remaining |
	remaining := responses asOrderedCollection.
	^ (GtRlEc2InstanceId
		withTransport: [ :request | 
			requests add: request.
			remaining removeFirst ]) instanceId
]

{ #category : #private }
GtRlEc2InstanceIdExamples >> readMetadataResponseWith: aClient lines: responseLines [
	| stream |
	stream := (String crlf join: responseLines) asByteArray readStream.
	^ aClient
		withDynamicVariablesDo: [ aClient readMetadataResponseFrom: stream ifInvalid: [ nil ] ]
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> shortInstanceId [
	<gtExample>
	| instanceId requests |
	requests := OrderedCollection new.
	instanceId := self
			readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
					ZnResponse ok: (ZnStringEntity text: 'i-1234abcd')}
			recordingRequests: requests.
	self assert: instanceId equals: 'i-1234abcd'.
	^ instanceId
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> socketErrorSkipsInstanceIdRequest [
	<gtExample>
	| requests reader |
	requests := OrderedCollection new.
	reader := GtRlEc2InstanceId
			withTransport: [ :request | 
				requests add: request.
				SocketError signal ].
	self assert: reader instanceId isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT).
	^ requests first
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> successfulInstanceId [
	<gtExample>
	| requests instanceId tokenRequest instanceIdRequest |
	requests := OrderedCollection new.
	instanceId := self
			readInstanceIdFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
					ZnResponse ok: (ZnByteArrayEntity bytes: 'i-0123456789abcdefc' utf8Encoded)}
			recordingRequests: requests.
	self assert: instanceId equals: 'i-0123456789abcdefc'.
	self assert: requests size equals: 2.
	tokenRequest := requests first.
	instanceIdRequest := requests second.
	self assert: tokenRequest method equals: #PUT.
	self
		assert: tokenRequest url asString
		equals: 'http://169.254.169.254/latest/api/token'.
	self
		assert: (tokenRequest headers at: 'X-aws-ec2-metadata-token-ttl-seconds')
		equals: '60'.
	self assert: (tokenRequest headers at: 'Content-Length') equals: '0'.
	self assert: tokenRequest hasEntity not.
	self assert: instanceIdRequest method equals: #GET.
	self
		assert: instanceIdRequest url asString
		equals: 'http://169.254.169.254/latest/meta-data/instance-id'.
	self
		assert: (instanceIdRequest headers at: 'X-aws-ec2-metadata-token')
		equals: 'sample-token'.
	self
		assert: (instanceIdRequest headers
				at: 'X-aws-ec2-metadata-token-ttl-seconds'
				ifAbsent: [ nil ]) isNil.
	^ requests
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> tokenConnectionFailure [
	<gtExample>
	| requests reader |
	requests := OrderedCollection new.
	reader := GtRlEc2InstanceId
			withTransport: [ :request | 
				requests add: request.
				ConnectionClosed signal ].
	self assert: reader instanceId isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT).
	^ requests first
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> transportParseErrorPropagates [
	<gtExample>
	| reader exception |
	reader := GtRlEc2InstanceId withTransport: [ :request | ZnParseError signal ].
	exception := [ reader instanceId.
		nil ] on: ZnParseError do: [ :error | error ].
	self assert: exception isNotNil.
	^ exception
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> truncatedFixedLengthResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulInstanceId second.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Type: text/plain' 'Content-Length: 8' '' 'body').
	self assert: response isNil.
	^ response
]

{ #category : #examples }
GtRlEc2InstanceIdExamples >> truncatedIdentityEncodedFixedLengthResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulInstanceId second.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Type: text/plain' 'Content-Encoding: identity' 'Content-Length: 8' '' 'body').
	self assert: response isNil.
	^ response
]
