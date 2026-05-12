; Include XorCrypt Types / 21.03.2026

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
; IDE Options = PureBasic 6.30 (Windows - x86)
; CursorPosition = 13
; Folding = -
; SharedUCRT
; CompileSourceDirectory