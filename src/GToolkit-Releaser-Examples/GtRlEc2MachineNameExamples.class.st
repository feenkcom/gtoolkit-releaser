Class {
	#name : #GtRlEc2MachineNameExamples,
	#superclass : #Object,
	#category : #'GToolkit-Releaser-Examples'
}

{ #category : #examples }
GtRlEc2MachineNameExamples >> blankName [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readNameFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						ZnResponse ok: (ZnStringEntity text: '  ')}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 2.
	^ requests second
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> blankTokenSkipsNameRequest [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readNameFromResponses: {ZnResponse ok: (ZnStringEntity text: Character tab asString)}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 1.
	^ requests first
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> completeFixedLengthResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulName second.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Type: text/plain' 'Content-Length: 4' '' 'Name').
	self assert: response isNotNil.
	self assert: response contents equals: 'Name' utf8Encoded.
	^ response
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> controlCharactersInTokenSkipNameRequest [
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
						readNameFromResponses: {ZnResponse
									ok: (ZnStringEntity text: 'sample-token' , character asString , 'suffix')}
						recordingRequests: requests) isNil ].
	self
		assert: (requests collect: #method) asArray
		equals: #(PUT PUT PUT PUT PUT PUT).
	^ requests
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> directRequestConfiguration [
	<gtExample>
	| requests tokenRequest nameRequest |
	requests := self successfulName.
	tokenRequest := self directRequestText: requests first.
	nameRequest := self directRequestText: requests second.
	self
		assert: (tokenRequest beginsWith: 'PUT /latest/api/token HTTP/1.1' , String crlf).
	self
		assert: (nameRequest
				beginsWith: 'GET /latest/meta-data/tags/instance/Name HTTP/1.1' , String crlf).
	self
		assert: (tokenRequest
				includesSubstring: 'X-aws-ec2-metadata-token-ttl-seconds: 60' , String crlf
				caseSensitive: false).
	self
		assert: (nameRequest
				includesSubstring: 'X-aws-ec2-metadata-token: sample-token' , String crlf
				caseSensitive: false).
	^ {tokenRequest.
		nameRequest}
]

{ #category : #private }
GtRlEc2MachineNameExamples >> directRequestText: aRequest [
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
GtRlEc2MachineNameExamples >> failedTokenSkipsNameRequest [
	<gtExample>
	| requests tokenResponse |
	requests := OrderedCollection new.
	tokenResponse := ZnResponse statusCode: 403.
	tokenResponse entity: (ZnStringEntity text: 'denied').
	self
		assert: (self readNameFromResponses: {tokenResponse} recordingRequests: requests) isNil.
	self assert: requests size equals: 1.
	^ requests first
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> invalidUtf8TokenSkipsNameRequest [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readNameFromResponses: {ZnResponse ok: (ZnByteArrayEntity bytes: #[255])}
				recordingRequests: requests) isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT).
	^ requests first
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> malformedMetadataResponse [
	<gtExample>
	| client invalidResponses |
	client := GtRlEc2MetadataClient forRequest: self successfulName second.
	invalidResponses := #(#('HTTP/1.1 invalid' '' '') #('HTTP/1.1 200 OK' 'Content-Length: junk' '' 'Name') #('HTTP/1.1 200 OK' 'Content-Length: -1' '' 'Name') #('HTTP/1.1 200 OK' 'Content-Length: 4' 'Content-Length: 8' '' 'Name') #('HTTP/1.1 200 OK' 'Content-Encoding: gzip' '' 'Name')).
	invalidResponses
		do: [ :lines | self assert: (self readMetadataResponseWith: client lines: lines) isNil ].
	^ invalidResponses
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> missingName [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readNameFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						ZnResponse statusCode: 404}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 2.
	^ requests second
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> nameRequestRedirect [
	<gtExample>
	| requests redirection |
	requests := OrderedCollection new.
	redirection := ZnResponse redirect: 'http://example.test/'.
	redirection entity: (ZnStringEntity text: 'ignored-name').
	self
		assert: (self
				readNameFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						redirection}
				recordingRequests: requests) isNil.
	self assert: requests size equals: 2.
	^ requests second
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> nameRequestTimeout [
	<gtExample>
	| requests reader |
	requests := OrderedCollection new.
	reader := GtRlEc2MachineName
			withTransport: [ :request | 
				requests add: request.
				request method = #PUT
					ifTrue: [ ZnResponse ok: (ZnStringEntity text: 'sample-token') ]
					ifFalse: [ ConnectionTimedOut signal ] ].
	self assert: reader name isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT GET).
	^ requests second
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> noUsableNameResponse [
	<gtExample>
	| requests |
	requests := OrderedCollection new.
	self
		assert: (self
				readNameFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
						nil}
				recordingRequests: requests) isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT GET).
	^ requests second
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> oversizedMetadataResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulName second.
	client maximumEntitySize: 3.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Length: 4' '' 'Name').
	self assert: response isNil.
	^ response
]

{ #category : #private }
GtRlEc2MachineNameExamples >> readMetadataResponseWith: aClient lines: responseLines [
	| stream |
	stream := (String crlf join: responseLines) asByteArray readStream.
	^ aClient
		withDynamicVariablesDo: [ aClient readMetadataResponseFrom: stream ifInvalid: [ nil ] ]
]

{ #category : #private }
GtRlEc2MachineNameExamples >> readNameFromResponses: responses recordingRequests: requests [
	| remaining |
	remaining := responses asOrderedCollection.
	^ (GtRlEc2MachineName
		withTransport: [ :request | 
			requests add: request.
			remaining removeFirst ]) name
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> socketErrorSkipsNameRequest [
	<gtExample>
	| requests reader |
	requests := OrderedCollection new.
	reader := GtRlEc2MachineName
			withTransport: [ :request | 
				requests add: request.
				SocketError signal ].
	self assert: reader name isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT).
	^ requests first
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> successfulName [
	<gtExample>
	| requests name tokenRequest nameRequest |
	requests := OrderedCollection new.
	name := self
			readNameFromResponses: {ZnResponse ok: (ZnStringEntity text: 'sample-token').
					ZnResponse ok: (ZnByteArrayEntity bytes: 'ci-daffy-duck-01' utf8Encoded)}
			recordingRequests: requests.
	self assert: name equals: 'ci-daffy-duck-01'.
	self assert: requests size equals: 2.
	tokenRequest := requests first.
	nameRequest := requests second.
	self assert: tokenRequest method equals: #PUT.
	self
		assert: tokenRequest url asString
		equals: 'http://169.254.169.254/latest/api/token'.
	self
		assert: (tokenRequest headers at: 'X-aws-ec2-metadata-token-ttl-seconds')
		equals: '60'.
	self assert: (tokenRequest headers at: 'Content-Length') equals: '0'.
	self assert: tokenRequest hasEntity not.
	self assert: nameRequest method equals: #GET.
	self
		assert: nameRequest url asString
		equals: 'http://169.254.169.254/latest/meta-data/tags/instance/Name'.
	self
		assert: (nameRequest headers at: 'X-aws-ec2-metadata-token')
		equals: 'sample-token'.
	self
		assert: (nameRequest headers
				at: 'X-aws-ec2-metadata-token-ttl-seconds'
				ifAbsent: [ nil ]) isNil.
	^ requests
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> tokenConnectionFailure [
	<gtExample>
	| requests reader |
	requests := OrderedCollection new.
	reader := GtRlEc2MachineName
			withTransport: [ :request | 
				requests add: request.
				ConnectionClosed signal ].
	self assert: reader name isNil.
	self assert: (requests collect: #method) asArray equals: #(PUT).
	^ requests first
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> transportParseErrorPropagates [
	<gtExample>
	| reader exception |
	reader := GtRlEc2MachineName withTransport: [ :request | ZnParseError signal ].
	exception := [ reader name.
		nil ] on: ZnParseError do: [ :error | error ].
	self assert: exception isNotNil.
	^ exception
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> truncatedFixedLengthResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulName second.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Type: text/plain' 'Content-Length: 8' '' 'Name').
	self assert: response isNil.
	^ response
]

{ #category : #examples }
GtRlEc2MachineNameExamples >> truncatedIdentityEncodedFixedLengthResponse [
	<gtExample>
	| client response |
	client := GtRlEc2MetadataClient forRequest: self successfulName second.
	response := self
			readMetadataResponseWith: client
			lines: #('HTTP/1.1 200 OK' 'Content-Type: text/plain' 'Content-Encoding: identity' 'Content-Length: 8' '' 'Name').
	self assert: response isNil.
	^ response
]
