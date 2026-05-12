; ***************************************************
; Module::IFF
; 11-05-2026 / PB v6.30
; Tiny module for loading IFF-ILBM or IFF-PBM images
; ***************************************************

; https://documentation.help/LightWave/ilbm.html
; https://moddingwiki.shikadi.net/wiki/Interchange_File_Format_(IFF)

DeclareModule	IFF

	#ID$			=	"26.5.11"
	#ID_NAME$	=	"IFF Module v"	+	#ID$

	Macro UINT16(a)
		((((a)<<8)&$FF00)|(((a)>>8)&$FF))
	EndMacro
	Macro UINT32(a)
		((((a)&$FF)<<24)|(((a)&$FF00)<<8)|(((a)>>8)&$FF00)|(((a)>>24)&$FF))
	EndMacro
	Macro MAKEID(a, b, c, d)
		((a)|((b)<<8)|((c)<<16)|((d)<<24))
	EndMacro
	; ------------------------------------------------------------------------------------------------
	; ChunkIDs
	#ID_ABIT	=	MAKEID('A','B','I','T')	; AMIGABasic
	#ID_ACBM	=	MAKEID('A','C','B','M')
	#ID_AMSC	=	MAKEID('A','M','S','C')	; AMOSCopy ripped
	#ID_ANHD	=	MAKEID('A','N','H','D')
	#ID_ANIM	=	MAKEID('A','N','I','M')	; Animation
	#ID_ANNO	=	MAKEID('A','N','N','O')	; Brilliance
	#ID_AUTH	=	MAKEID('A','U','T','H')	; Author
	#ID_BMHD	=	MAKEID('B','M','H','D')	; Bitmap Header
	#ID_BODY	=	MAKEID('B','O','D','Y')	; Bitmap Data
	#ID_CAMG	=	MAKEID('C','A','M','G')	; View Modes
	#ID_CMAP	=	MAKEID('C','M','A','P')	; Color Map
	#ID_CNRG	=	MAKEID('C','N','R','G')
	#ID_COPY	=	MAKEID('(','C',')',' ')	; Copyright
	#ID_DDPS	=	MAKEID('D','D','P','S')
	#ID_DEST	=	MAKEID('D','E','S','T')	; Displaymode on destination
	#ID_DLTA	=	MAKEID('D','L','T','A')
	#ID_DPAN	=	MAKEID('D','P','A','N')
	#ID_FORM	=	MAKEID('F','O','R','M') ; IFF file
	#ID_GIF8	=	MAKEID('G','I','F','8')
	#ID_GRAB	=	MAKEID('G','R','A','B')	; Hotspot
	#ID_ILBM	=	MAKEID('I','L','B','M')	; Interleaved Bitmap (Planar)
	#ID_JUNK	=	MAKEID('J','U','N','K')	; Unused data
	#ID_LIST	=	MAKEID('L','I','S','T')
	#ID_PBM	=	MAKEID('P','B','M',' ') ; Portable Bitmap (Chunky)
	#ID_PCHG	=	MAKEID('P','C','H','G')	; Colorchanges while display
	#ID_PROP	=	MAKEID('P','R','O','P')
	#ID_VERS	=	MAKEID('V','E','R','S')	; Version of file
	; ------------------------------------------------------------------------------------------------
	; ViewModes
	#camgLace       = $0004 ; Interlaced
	#camgEHB        = $0080	; Extra Half Bright
	#camgHAM        = $0800	; Hold And Modify
	#camgHiRes      = $8000	; High Resolution
	#camgSuperHiRes = $0020	; Super High Resolution
	; ------------------------------------------------------------------------------------------------
	Enumeration BitmapHeaderCmp
		#cmpNone     ; No compression
		#cmpByteRun1 ; ByteRun1 encoding
	EndEnumeration
	; ------------------------------------------------------------------------------------------------
	Structure BYTES
		b.b[0]
	EndStructure
	Structure UBYTES
		b.a[0]
	EndStructure
	Structure IFF_RGB8
		r.a
		g.a
		b.a
	EndStructure
	Structure IFF_BMHD
		w.u           ; UWORD
		h.u			  ; UWORD
		x.w			  ; WORD
		y.w			  ; WORD
		nPlanes.a	  ; UBYTE
		masking.a	  ; UBYTE
		compression.a ; UBYTE
		pad.a			  ; UBYTE
		tColor.u		  ; UWORD
		xAspect.a	  ; UBYTE
		yAspect.a	  ; UBYTE
		pageWidth.w	  ; WORD
		pageHeight.w  ; WORD
	EndStructure
	Structure IFF_CMAP
		c.IFF_RGB8[0]
	EndStructure
	Structure IFF_Chunk
		id.l
		size.l
		bytes.UBYTES
	EndStructure
	Structure IFF_Header
		id.l
		size.l
		name.l
		chunk.UBYTES
	EndStructure

	Declare	Check(*Memory.IFF_Header)
	Declare	Catch(ID, *Memory.IFF_Header, MemSize.q, KeepAspect=#True, ResizeMode=#PB_Image_Raw)
	Declare	Load(ID, FileName$, KeepAspect=#True, ResizeMode=#PB_Image_Raw)

EndDeclareModule

Module	IFF

	Procedure	UnPackBits(*bh.IFF_BMHD, *packedBits.BYTES, packedSize, rowBytes)

		Protected i, j, k, v, unpackedSize, *unpackedBits.BYTES

		unpackedSize = 1 + ( *bh\h * rowBytes * *bh\nPlanes )

		If unpackedSize
			*unpackedBits = AllocateMemory(unpackedSize)
			If *unpackedBits
				While i < packedSize
					v = *packedBits\b[i]
					If v >= 0
						For j = 0 To v
							*unpackedBits\b[k] = *packedBits\b[i + 1 + j]
							k + 1
						Next
						i + j
					ElseIf v <> -128
						v	=	-v
						For j = 0 To v
							*unpackedBits\b[k] = *packedBits\b[i + 1]
							k + 1
						Next
						i + 1
					EndIf
					i + 1
				Wend
			EndIf
		EndIf

		ProcedureReturn *unpackedBits

	EndProcedure

	Procedure	Catch_PBM_8(*bh.IFF_BMHD, *bp.UBYTES, Array cmap.l(1))

		Protected	x, y, i
		Protected	w = *bh\w - 1, h = *bh\h - 1

		For	y = 0 To h
			For	x = 0 To w
				Plot(x, y, cmap(*bp\b[i]))
				i	+	1
			Next
		Next

	EndProcedure
	Procedure	Catch_PBM_24(*bh.IFF_BMHD, *bp.UBYTES)

		Protected x, y, i
		Protected	w = *bh\w - 1, h = *bh\h - 1

		For	y = 0 To h
			For	x = 0 To w
				Plot(x, y, RGB(*bp\b[i], *bp\b[i+1], *bp\b[i+2]))
				i	+	3
			Next
		Next

	EndProcedure

	Procedure	Catch_ILBM_8(*bh.IFF_BMHD, *bp.UBYTES, rowBytes, camg.l, cmapSize.l, Array cmap.l(1))

		Protected	i, x, y, c, p, plane, mbits, mask, hbits, Dim pixels(*bh\w)
		Protected	w = *bh\w - 1, h = *bh\h - 1

		If camg & #camgHAM
			hbits = 4
			If *bh\nPlanes > 6 : hbits + 2 : EndIf
			mbits = 8 - hbits
			mask = (1 << hbits) - 1
		EndIf

		If camg & #camgEHB
			c	=	(cmapSize / 3) - 1
			For	i	=	0	To	c
				cmap(i+32) = RGB(Red(cmap(i)) >> 1, Green(cmap(i)) >> 1, Blue(cmap(i)) >> 1)
			Next
		EndIf

		For y = 0 To h

			For plane = 0 To *bh\nPlanes - 1
				For x = 0 To w
					If *bp\b[x >> 3] & ( 128 >> ( x % 8 ) )
						pixels(x) | ( 1 << plane )
					EndIf
				Next
				*bp + rowBytes
			Next

			For x = 0 To w
				If camg & #camgHAM
					p = pixels(x)
					Select p >> hbits
						Case 0	: c = cmap(p & mask)
						Case 1	: c = RGB(Red(c), Green(c), ( p & mask ) << mbits)
						Case 2	: c = RGB(( p & mask ) << mbits, Green(c), Blue(c))
						Case 3	: c = RGB(Red(c), ( p & mask ) << mbits, Blue(c))
					EndSelect
				Else
					c = cmap(pixels(x))
				EndIf
				Plot(x, y, c)
				pixels(x)	=	0
			Next

			;c	=	0

		Next

	EndProcedure
	Procedure	Catch_ILBM_24(*bh.IFF_BMHD, *bp.UBYTES, rowBytes)

		Protected x, y, plane, p0, p1, p2
		Protected Dim m(*bh\w), Dim r(*bh\w), Dim g(*bh\w), Dim b(*bh\w)

		Protected	w = *bh\w - 1, h = *bh\h - 1, p = *bh\nPlanes - 1

		For x = 0 To w : m(x) = 128 >> ( x % 8 ) : Next

		For y = 0 To h
			For plane = 0 To p

				p0 = 1 <<   plane
				p1 = 1 << ( plane -  8 )
				p2 = 1 << ( plane - 16 )

				If plane < 8
					For x = 0 To w
						If *bp\b[x >> 3] & m(x) : r(x) | p0 : EndIf
					Next
				ElseIf plane > 15
					For x = 0 To w
						If *bp\b[x >> 3] & m(x) : b(x) | p2 : EndIf
					Next
				Else
					For x = 0 To w
						If *bp\b[x >> 3] & m(x) : g(x) | p1 : EndIf
					Next
				EndIf

				*bp + rowBytes

			Next

			For x = 0 To w
				Plot(x, y, RGB(r(x), g(x), b(x)))
				r(x) = 0 : g(x) = 0 : b(x) = 0
			Next

		Next

	EndProcedure

	; -----------------------------------------------------------------------------------------------

	Procedure	Check(*Memory.IFF_Header)

		If *Memory	>	#Null
			If	*Memory\name	=	#ID_ANIM	; IFF-Anim?
				*Memory	+	12
			EndIf
			If *Memory\id = #ID_FORM And (*Memory\name = #ID_ILBM Or *Memory\name <> #ID_PBM)
				*Memory\size = UINT32(*Memory\size)
				If *Memory\size >	SizeOf(IFF_BMHD)
					ProcedureReturn	#True
				EndIf
			EndIf
		EndIf

		ProcedureReturn	#False

	EndProcedure
	Procedure	Catch(ID, *Memory.IFF_Header, MemSize.q, KeepAspect=#True, ResizeMode=#PB_Image_Raw)

		Static	Image	; must as return by a dll

		Protected i, rowBytes.w, camg.l, cmapSize.l, *bp, *eof, *bodyUnpacked
		Protected *ck.IFF_Chunk, *bh.IFF_BMHD, *cmap.IFF_CMAP, Dim cmap.l(256)
		Protected xRes.d, yRes.d

		If *Memory	<=	#Null		:	ProcedureReturn	#Null				:	EndIf
		If	MemSize	>	*Memory	:	MemSize	-	*Memory					:	EndIf
		If	MemSize	<=	#Null		:	MemSize	=	MemorySize(*Memory)	:	EndIf

		If	PeekL(*Memory + 8)	=	#ID_ANIM	; IFF-Anim?
			*Memory	+	12							; Offset to 1. Frame
			MemSize	-	12
		EndIf

		If *Memory\id <> #ID_FORM Or (*Memory\name <> #ID_ILBM And *Memory\name <> #ID_PBM And *Memory\name <> #ID_ACBM)	:	ProcedureReturn	#Null	:	EndIf

		*Memory\size = UINT32(*Memory\size)	:	;If *Memory\size <	SizeOf(IFF_BMHD) Or *Memory\size > MemSize	:	ProcedureReturn	#Null	:	EndIf

		*eof	=	*Memory + MemSize
		*ck	=	*Memory\chunk

		Image	=	#Null

		While *ck

			*ck\size	=	UINT32(*ck\size)

			If *ck\size & 1
				*ck\size + 1
			EndIf

			Select *ck\id
				Case #ID_BMHD
					*bh = *ck\bytes
					*bh\w = UINT16(*bh\w)
					*bh\h = UINT16(*bh\h)
					rowBytes = ( ( ( *bh\w + 15 ) >> 4 ) << 1 )

				Case #ID_CAMG
					camg = UINT32(PeekL(*ck\bytes))

				Case #ID_CMAP
					*cmap = *ck\bytes
					cmapSize = *ck\size
					For i = 0 To ( cmapSize / 3 ) - 1
						cmap(i) = RGB(*cmap\c[i]\r, *cmap\c[i]\g, *cmap\c[i]\b)
					Next

				Case #ID_BODY, #ID_ABIT

					*bp = *ck\bytes

					If *bh\compression = #cmpByteRun1
						*bodyUnpacked = UnPackBits(*bh, *ck\bytes, *ck\size, rowBytes)
						*bp = *bodyUnpacked
					EndIf

					If *bp And *bh

						Image = CreateImage(ID, *bh\w, *bh\h, 24, #Black)

						If Image

							If	ID	=	#PB_Any	:	ID	=	Image	:	EndIf

							If StartDrawing(ImageOutput(ID))
								Select *Memory\name
									Case #ID_ILBM
										If *bh\nPlanes >= 24
											Catch_ILBM_24(*bh, *bp, rowBytes)
										Else
											Catch_ILBM_8(*bh, *bp, rowBytes, camg, cmapSize, cmap())
										EndIf
									Case #ID_PBM
										If *bh\nPlanes >= 24
											Catch_PBM_24(*bh, *bp)
										Else
											Catch_PBM_8(*bh, *bp, cmap())
										EndIf
								EndSelect
								StopDrawing()
							EndIf

							If KeepAspect = #False
								If *bh\xAspect = 0 Or *bh\yAspect = 0
									*bh\xAspect = 10 : *bh\yAspect = 11
								EndIf
								xRes = 1.0 + ( *bh\xAspect / *bh\yAspect )
								yRes = 1.0 + ( *bh\yAspect / *bh\xAspect )
								ResizeImage(ID, *bh\w * xRes, *bh\h * yRes, ResizeMode)
							EndIf

						EndIf
					EndIf

					If	*bodyUnpacked
						FreeMemory(*bodyUnpacked)
					EndIf
					Break

			EndSelect

			If *ck < *eof
				*ck + 8 + *ck\size
			Else
				*ck = 0
			EndIf

		Wend

		ProcedureReturn	Image

	EndProcedure
	Procedure	Load(ID, FileName$, KeepAspect=#True, ResizeMode=#PB_Image_Raw)

		Static	image

		Protected file, fileSize.q, *fileData

		image	=	#Null

		file = ReadFile(#PB_Any, FileName$)

		If file

			fileSize = Lof(file)

			If fileSize > 0
				*fileData = AllocateMemory(fileSize, #PB_Memory_NoClear)
				If *fileData
					If ReadData(file, *fileData, fileSize) > 0
						image	=	Catch(ID, *fileData, fileSize, KeepAspect, ResizeMode)
					EndIf
					FreeMemory(*fileData)
				EndIf
			EndIf

			CloseFile(file)

		EndIf

		ProcedureReturn image

	EndProcedure

EndModule
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = BAB5
; CompileSourceDirectory