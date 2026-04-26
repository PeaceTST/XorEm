; *************************************
; Module::RTF (Tiny RichEdit)
; 23.02.2026 / PB v6.30
; Peace^Testaware
; *************************************

; https://learn.microsoft.com/de-de/windows/win32/api/richedit/
; https://learn.microsoft.com/de-de/windows/win32/api/richedit/ne-richedit-textmode

DeclareModule	RTF

	#ID$			=	"26.2.23"
	#ID_NAME$	=	"RTF Module v"	+	#ID$

	;Declare	Stream_File(dwCookie, *pbBuff, cb, *pcb.Long)
	;Declare	Stream_Memory(dwCookie, *pbBuff, cb, *pcb.LONG)

	Global	ES.EDITSTREAM
	Global	*RTF

	Declare	Catch(*Memory, Gadget, Flags=#SF_RTF)
	Declare	Load(File$, Gadget, Flags=#SF_RTF)
	Declare	Replace(Gadget, Search$, Replace$, Flags=#Null, Sel=#Null)
	Declare	Gadget(Gadget, x, y, Width, Height, Text$, Flags=0)

EndDeclareModule

Module	RTF

	Procedure	Stream_Memory(dwCookie, *pbBuff, cb, *pcb.LONG)

		CopyMemory(*RTF, *pbBuff, cb)

		*RTF		+	cb
		*pcb\l	=	cb

		ProcedureReturn	#Null

	EndProcedure
	Procedure	Stream_File(dwCookie, *pbBuff, cb, *pcb.Long)

		Protected	iLength.q

		iLength	=	Lof(dwCookie)	-	Loc(dwCookie)

		If	iLength	>	cb
			ReadData(dwCookie, *pbBuff, cb)
			*pcb\l	=	cb
		Else
			ReadData(dwCookie, *pbBuff, iLength)
			*pcb\l	=	iLength
		EndIf

		ProcedureReturn	#Null

	EndProcedure

	Procedure	Catch(*Memory, Gadget, Flags=#SF_RTF)

		Protected	*hG = GadgetID(Gadget)

		*RTF	=	*Memory
		ES\pfnCallback	=	@Stream_Memory()

		SendMessage_(*hG, #EM_SETTEXTMODE, #TM_RICHTEXT, 0)	; *** IMPORTANT to use \RTF ***

		SendMessage_(*hG, #WM_SETREDRAW, 0, 0)	; no update of gadget for fast insert text
		SendMessage_(*hG, #EM_STREAMIN, Flags, @ES)	; stream memory RTF-Text
		SendMessage_(*hG, #WM_SETREDRAW, 1, 0)	; activate redraw

		SendMessage_(*hG, #EM_SETSEL, 0, 0)		; cursor to pos 0,0
		InvalidateRect_(*hG, 0, #True)			; redraw text

	EndProcedure
	Procedure	Load(File$, Gadget, Flags=#SF_RTF)

		Protected	*hG = GadgetID(Gadget)

		ES\dwCookie	=	ReadFile(#PB_Any, File$)

		If ES\dwCookie

			SendMessage_(*hG, #EM_SETTEXTMODE, #TM_RICHTEXT, 0)	; *** IMPORTANT to use \RTF ***
			
			ES\pfnCallback	=	@Stream_File()
			
			SendMessage_(*hG, #WM_SETREDRAW, 0, 0)	; no update of gadget for fast insert text
			SendMessage_(*hG, #EM_STREAMIN, Flags, @ES)	; stream file RTF-Text
			SendMessage_(*hG, #WM_SETREDRAW, 1, 0)	; activate redraw

			SendMessage_(*hG, #EM_SETSEL, 0, 0)		; cursor to pos 0,0
			InvalidateRect_(*hG, 0, #True)			; redraw text

			CloseFile(ES\dwCookie)

		EndIf

	EndProcedure
	Procedure	Replace(Gadget, Search$, Replace$, Flags=#Null, Sel=#Null)

	; Description .......:  Replace a Word (not all in the Text!)
	; Parameter(s) ......:  Search$   - Text to Replace
	;                       Replace$  - New Text, Replaces the Text in 'ToReplace'
	;                       Flags.i   - Search-Options:
	;                                   0              - Normal
	;                                   #FR_MATCHCASE  - Matchcase-Search
	;                                   #FR_Wholeword  - Whole words, no subwords
	; Return value(s) ...:  #True if Repaced something

	Protected	*hG	=	GadgetID(Gadget)
	Protected	ft.FINDTEXTEX, cr.CHARRANGE, Found

	SendMessage_(*hG, #EM_EXGETSEL, 0, @cr)

	ft\lpstrText		=	@Search$

	If	Sel	=	#Null
		ft\chrg\cpMin	=	cr\cpMax
		ft\chrg\cpMax	=	-1
	Else
		ft\chrg\cpMin	=	cr\cpMin
		ft\chrg\cpMax	=	cr\cpMax
	EndIf

	Flags|#FR_DOWN

	SendMessage_(*hG, #EM_SETSEL, 0, 0)

	Found	=	SendMessage_(*hG, #EM_FINDTEXT, Flags, @ft)

	If Found > -1

		cr\cpMin	=	Found
		cr\cpMax	=	Found	+	Len(Search$)
		SendMessage_(*hG, #EM_EXSETSEL,	0, @cr)
		SendMessage_(*hG, #EM_REPLACESEL, #True, @Replace$)

		;Found	+ Len(Replace$)
		;SendMessage_(*hG, #EM_SETSEL, cr\cpMin, Found)

		ProcedureReturn	#True

	EndIf

EndProcedure
	Procedure	Gadget(Gadget, x, y, Width, Height, Text$, Flags=0)
		
		*hG	=	EditorGadget(Gadget, x, y, Width, Height, Flags)
		
		If	Gadget	=	#PB_Any
			Gadget	=	*hG
			*hG		=	GadgetID(Gadget)
		EndIf
		
		;DisableGadget(Gadget, 1)
		
		;SetWindowTheme_(*hG, @"", @"")
		SetWindowLongPtr_(*hG, #GWL_EXSTYLE, 0)
		;SendMessage_(*hG, #EM_SHOWSCROLLBAR, #SB_HORZ, #False)
		;SendMessage_(*hG, #EM_SHOWSCROLLBAR, #SB_VERT, #False)
		SetWindowPos_(*hG, 0, 0, 0, 0, 0, #SWP_NOMOVE | #SWP_NOSIZE | #SWP_FRAMECHANGED)

		SendMessage_(*hG, #EM_SETTEXTMODE, #TM_RICHTEXT, 0)
		SetGadgetText(Gadget, Text$)
		
		ProcedureReturn	Gadget
		
	EndProcedure

EndModule
; IDE Options = PureBasic 6.30 (Windows - x86)
; Folding = D9
; SharedUCRT
; CompileSourceDirectory