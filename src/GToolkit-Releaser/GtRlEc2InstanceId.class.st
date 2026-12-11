Class {
	#name : #GtRlEc2InstanceId,
	#superclass : #Object,
	#instVars : [
		'transport'
	],
	#category : #'GToolkit-Releaser-ChecksRunner'
}

{ #category : #accessing }
GtRlEc2InstanceId class >> current [
	^ (self
		withTransport: [ :request | (GtRlEc2MetadataClient forRequest: request) fetchResponse ])
		instanceId
]

{ #category : #'instance creation' }
GtRlEc2InstanceId class >> withTransport: aBlock [
	^ self new
		transport: aBlock;
		yourself
]

{ #category : #accessing }
GtRlEc2InstanceId >> instanceId [
	| token instanceId |
	token := self token.
	token ifNil: [ ^ nil ].
	(token
		anySatisfy: [ :character | character codePoint < 32 or: [ character codePoint between: 127 and: 159 ] ])
		ifTrue: [ ^ self logMetadataFailure: 'token contains control characters' for: #PUT ].
	instanceId := self instanceIdWithToken: token.
	instanceId ifNil: [ ^ nil ].
	(self isValidInstanceId: instanceId)
		ifFalse: [ ^ self logMetadataFailure: 'invalid instance ID' for: #GET ].
	^ instanceId
]

{ #category : #private }
GtRlEc2InstanceId >> instanceIdWithToken: aToken [
	^ self
		textForMethod: #GET
		path: '/latest/meta-data/instance-id'
		header: 'X-aws-ec2-metadata-token'
		value: aToken
]

{ #category : #private }
GtRlEc2InstanceId >> isValidInstanceId: aString [
	^ (#(10 19) includes: aString size)
		and: [ (aString beginsWith: 'i-')
				and: [ (aString copyFrom: 3 to: aString size)
						allSatisfy: [ :character | '0123456789abcdef' includes: character ] ] ]
]

{ #category : #private }
GtRlEc2InstanceId >> logMetadataFailure: aReason for: aMethod [
	| lookup |
	lookup := aMethod = #PUT ifTrue: [ 'token' ] ifFalse: [ 'instance ID' ].
	Stdio stdout
		<< ('EC2 metadata ' , lookup , ' lookup failed (' , aReason , ')' , String lf);
		flush.
	^ nil
]

{ #category : #private }
GtRlEc2InstanceId >> textForMethod: aMethod path: aPath header: aHeader value: aValue [
	| url request response contents |
	url := ('http://169.254.169.254' , aPath) asZnUrl.
	request := ZnRequest empty.
	request requestLine
		uri: url;
		method: aMethod.
	request headers
		at: 'Host' put: url authority;
		at: aHeader put: aValue.
	aMethod = #PUT ifTrue: [ request headers at: 'Content-Length' put: '0' ].
	response := [ transport value: request ]
			on: NetworkError , SocketError
			do: [ :exception | ^ self logMetadataFailure: exception class name for: aMethod ].
	response
		ifNil: [ ^ self logMetadataFailure: 'no usable response' for: aMethod ].
	response isSuccess
		ifFalse: [ ^ self logMetadataFailure: 'HTTP ' , response code printString for: aMethod ].
	contents := response contents.
	(contents isKindOf: ByteArray)
		ifTrue: [ [ contents := contents utf8Decoded ]
				on: ZnCharacterEncodingError
				do: [ :exception | ^ self logMetadataFailure: 'invalid UTF-8' for: aMethod ] ].
	(contents isString and: [ contents isAllSeparators not ])
		ifTrue: [ ^ contents ].
	^ self logMetadataFailure: 'empty or non-text response' for: aMethod
]

{ #category : #private }
GtRlEc2InstanceId >> token [
	^ self
		textForMethod: #PUT
		path: '/latest/api/token'
		header: 'X-aws-ec2-metadata-token-ttl-seconds'
		value: '60'
]

{ #category : #private }
GtRlEc2InstanceId >> transport: aBlock [
	transport := aBlock
]
