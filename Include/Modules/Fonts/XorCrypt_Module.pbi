; *************************************
; Module::XorCrypt
; 26-03-2026 / PB v6.30
; Peace^Testaware
; *************************************

DeclareModule	XorCrypt

	#ID$			=	"26.3.26"
	#ID_NAME$	=	"XorCrypt Module v"	+	#ID$

	UseSHA3Fingerprint()
	UseCRC32Fingerprint()

	;IncludeFile	"XorCrypt_Types.pbi"
	#XORCRYPT_ERR_OK				=	0	; crypted (and correct password)
	#XORCRYPT_ERR_NOTCRYPTED	=	-1	; not crypted
	#XORCRYPT_ERR_PASSWORD		=	-2	; crypted, wrong password
	#XORCRYPT_ERR_FILE			=	-3	; file-error
	#XORCRYPT_ERR_MEMORY			=	-4	; out of memory
	#XORCRYPT_ERR_ANY				=	-5	; no filename, no password

	Structure	RS_XorHeader
		ID.l		; XOR!
		iCRC32.l	; Password - Hash
	EndStructure

	Structure	RS_XorCrypt
		*Memory.Long
		Length.q
		Password$
		iCRC32.l
		*Callback
	EndStructure

	Macro	ID_MAGIC(a,b,c,d)
		((a)|(b<<8)|(c<<16)|(d<<24))
	EndMacro

	#ID_XOR	=	ID_MAGIC('X','O','R','!')
	
	Global	RS_XorCrypt.RS_XorCrypt

	Declare	Crypt(*Memory.Ascii, Length.q, Password$)

	Declare		SetCallback(*Proc)

	Declare		SetPassword(Password$)
	Declare$	GetPassword()

	Declare		IsCrypted(File$, Mode=0)
	Declare		Free()
	Declare		Load(File$)
	Declare.q	Save(File$, Mode)

	Declare		IsCryptedMemory(*Memory.RS_XorHeader, Mode=0)
	Declare.q	LoadMemory(*Memory.RS_XorHeader, Length.q)
	Declare.q	SaveMemory(File$, *Memory, Length.q, Mode)

EndDeclareModule

Module	XorCrypt

	EnableExplicit

	Procedure	Crypt(*Memory.Ascii, Length.q, Password$)

		Protected	iRetVal, iTime.q, a.q, *b

		; No Password, no memory?
		If	Password$	=	""	Or
		  	*Memory		<=	0	Or
		  	Length		<=	0
			ProcedureReturn	#XORCRYPT_ERR_ANY
		EndIf

		Protected	*Finish, *Password.Character

		If	RS_XorCrypt\Callback
			CallFunctionFast(RS_XorCrypt\Callback, 0)
		EndIf

		Password$	=	StringFingerprint(Password$, #PB_Cipher_SHA3, 512)	; 512 chr
		*Password	=	@Password$
		*Finish		=	*Memory	+	Length

		*b	=	*Memory

		While	*Memory	<	*Finish

			If	*Memory\a	And	*Memory\a	<>	*Password\c

				*Memory\a	!	*Password\c
				*Password	+	SizeOf(Character)

				If	*Password\c	=	#Null
					*Password	=	@Password$
				EndIf

			EndIf

			If	RS_XorCrypt\Callback	And	iTime	<	ElapsedMilliseconds()
				a	=	*Memory	-	*b
				iRetVal	=	CallFunctionFast(RS_XorCrypt\Callback, Int(100.0 / Length * a))
				If	iRetVal	:	Break	:	EndIf
				iTime	=	ElapsedMilliseconds()	+	10
			EndIf

			*Memory	+	SizeOf(Ascii)

		Wend

		ProcedureReturn	iRetval

	EndProcedure

	Procedure	SetCallback(*Proc)
		; *Proc = @Procedure(Percent.f)
		; Return -1 to cancel encryption
		RS_XorCrypt\Callback	=	*Proc
	EndProcedure

	Procedure	SetPassword(Password$)
		RS_XorCrypt\Password$	=	Password$
		RS_XorCrypt\iCRC32		=	Val("$" + StringFingerprint(Password$, #PB_Cipher_CRC32))
	EndProcedure
	Procedure$	GetPassword()
		ProcedureReturn	RS_XorCrypt\Password$
	EndProcedure

	Procedure	IsCrypted(File$, Mode=0)

		; Check if File$ is crypted
		; Mode<>0:	check if crypted & correct password

		; Return:	#XORCRYPT_ERR_OK	=	crypted (and correct password)

		Protected	ID, iRetVal, iHeader.RS_XorHeader

		ID	=	ReadFile(#PB_Any, File$)
		If	ID	<=	#Null	:	ProcedureReturn	#XORCRYPT_ERR_FILE	:	EndIf
		ReadData(ID, @iHeader, SizeOf(RS_XorHeader))
		CloseFile(ID)

		If	iHeader\ID	=	#ID_XOR
			If	Mode
				If	iHeader\iCRC32	=	RS_XorCrypt\iCRC32	; Val("$" + StringFingerprint(Password$, #PB_Cipher_CRC32))
					iRetVal	=	#XORCRYPT_ERR_OK
				Else
					iRetVal	=	#XORCRYPT_ERR_PASSWORD
				EndIf
			Else
				iRetVal	=	#XORCRYPT_ERR_OK
			EndIf
		Else
			iRetVal	=	#XORCRYPT_ERR_NOTCRYPTED
		EndIf

		ProcedureReturn	iRetVal

	EndProcedure
	Procedure	Free()

		With	RS_XorCrypt

			If	\Memory
				FreeMemory(\Memory)
			EndIf

			\Memory	=	#Null
			\Length	=	#Null

		EndWith

	EndProcedure
	Procedure	Load(File$)

		; Return:	OK = #XORCRYPT_ERR_OK

		Protected	ID, IsXOR

		With	RS_XorCrypt

			Free()

			If	File$	=	""	Or	\Password$	=	""	:	ProcedureReturn	#XORCRYPT_ERR_ANY	:	EndIf

			; *****************************************************************************************************************
			; Check if already crypted
			; *****************************************************************************************************************
			IsXOR	=	IsCrypted(File$, 1)
			If	IsXOR	=	#XORCRYPT_ERR_FILE	Or	IsXOR	=	#XORCRYPT_ERR_PASSWORD
				ProcedureReturn	IsXOR
			EndIf

			; *****************************************************************************************************************
			; Load file to memory and en- / decrypt
			; *****************************************************************************************************************
			ID	=	ReadFile(#PB_Any, File$)	:	If	ID	=	#Null	:	ProcedureReturn	#XORCRYPT_ERR_FILE	:	EndIf

			\Length	=	Lof(ID)
			\Memory	=	AllocateMemory(\Length + SizeOf(RS_XorHeader))	; 8 Nullbytes (for preview)

			If	\Memory
				\Length	=	ReadData(ID, \Memory, \Length)
			EndIf

			CloseFile(ID)

			If	\Memory

				If	IsXOR	=	#XORCRYPT_ERR_OK	; *** Crypted -> skip header ***
					\Length	-	SizeOf(RS_XorHeader)
					MoveMemory(\Memory + SizeOf(RS_XorHeader), \Memory, \Length)
					PokeL(\Memory + \Length, #Null)	; Finish with Nullbytes
				EndIf

				Crypt(\Memory, \Length, \Password$)

			Else

				ProcedureReturn	#XORCRYPT_ERR_MEMORY

			EndIf

			ProcedureReturn	#XORCRYPT_ERR_OK

		EndWith

	EndProcedure
	Procedure.q	Save(File$, Mode)

		; Mode = 0 -> Save data
		; Mode = 1 -> Save XORCryptHeader + data
		
		; Return:	<	0	Error
		;				>	0	OK (size of saved file)

		Protected	ID, iSize.q

		With	RS_XorCrypt

			If	File$	=	""	Or	\Password$	=	""	Or	\Memory	<=	0	:	ProcedureReturn	#XORCRYPT_ERR_ANY		:	EndIf

			ID	=	CreateFile(#PB_Any, File$)	:	If	ID	=	#Null		:	ProcedureReturn	#XORCRYPT_ERR_FILE	:	EndIf

			; EnCrypted? -> write XorEm-Header
			; LONG ID [XOR!]
			; LONG Hash [CRC32]
			If	Mode
				WriteLong(ID, #ID_XOR)
				WriteLong(ID, \iCRC32)	; Val("$" + StringFingerprint(\Password$, #PB_Cipher_CRC32)))
				iSize	=	SizeOf(RS_XorHeader)
			EndIf

			; write de-/encrypted data
			iSize	+	WriteData(ID, \Memory, \Length)

			CloseFile(ID)

		EndWith

		Delay(10)

		ProcedureReturn	iSize

	EndProcedure

	Procedure	IsCryptedMemory(*Memory.RS_XorHeader, Mode=0)

		Protected	iRetVal

		If	*Memory\ID	=	#ID_XOR
			If	Mode
				If	*Memory\iCRC32	=	RS_XorCrypt\iCRC32	; Val("$" + StringFingerprint(Password$, #PB_Cipher_CRC32))
					iRetVal	=	#XORCRYPT_ERR_OK	; crypted & correct password
				Else
					iRetVal	=	#XORCRYPT_ERR_PASSWORD	; crypted wrong password
				EndIf
			Else
				iRetVal	=	#XORCRYPT_ERR_OK	; crypted (no password check)
			EndIf
		Else
			iRetVal	=	#XORCRYPT_ERR_NOTCRYPTED	; not crypted
		EndIf

		ProcedureReturn	iRetVal

	EndProcedure
	Procedure.q	LoadMemory(*Memory.RS_XorHeader, Length.q)
		
		; Return:	<	0	=	Error
		;				>	0	=	Size of crypted data

		Protected	ID, IsXOR, iHeader.RS_XorHeader

		With	RS_XorCrypt

			If	*Memory	=	0	Or
			  	Length	=	0	Or
			  	\Password$	=	""
				ProcedureReturn	#XORCRYPT_ERR_ANY
			EndIf

			; *****************************************************************************************************************
			; Check if already crypted
			; *****************************************************************************************************************
			If	*Memory\ID	=	#ID_XOR	; Crypt-Header?

				If	*Memory\iCRC32	<>	\iCRC32	; Correct Password?
					ProcedureReturn	#XORCRYPT_ERR_PASSWORD	; Error = Wrong Password!
				EndIf

				IsXOR	=	SizeOf(RS_XorHeader)	; Skip size of header Long ID + Long CRC32

			EndIf
			; *****************************************************************************************************************

			If	IsXOR	; *** Crypted -> skip header to encrypt ***
				Length	-	IsXOR
				MoveMemory(*Memory + IsXOR, *Memory, Length)
				PokeL(*Memory + Length, #Null)	; Finish with Nullbytes
			EndIf

			Crypt(*Memory, Length, \Password$)

			ProcedureReturn	Length

		EndWith

	EndProcedure
	Procedure.q	SaveMemory(File$, *Memory, Length.q, Mode)

		; Mode = 0 -> Save data
		; Mode = 1 -> Save XORCryptHeader + data

		; Return:	<	0	=	Error
		;				>	0	=	OK (size of saved data)

		Protected	ID, iSize.q

		With	RS_XorCrypt

			If	File$			=	""	Or
			  	\Password$	=	""	Or
			  	*Memory		<=	0	Or
			  	Length		<=	0
				ProcedureReturn	#XORCRYPT_ERR_ANY
			EndIf

			ID	=	CreateFile(#PB_Any, File$)	:	If	ID	=	#Null	:	ProcedureReturn	#XORCRYPT_ERR_FILE	:	EndIf

			; EnCrypted? -> write XorEm-Header
			; LONG ID [XOR!]
			; LONG Hash
			If	Mode
				WriteLong(ID, #ID_XOR)
				WriteLong(ID, \iCRC32)	; Val("$" + StringFingerprint(\Password$, #PB_Cipher_CRC32)))
				iSize	=	SizeOf(RS_XorHeader)
			EndIf

			; write de-/encrypted data
			iSize	+	WriteData(ID, *Memory, Length)

			CloseFile(ID)

		EndWith

		Delay(500)

		ProcedureReturn	iSize

	EndProcedure

EndModule
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = RAw
; SharedUCRT
; CompileSourceDirectory