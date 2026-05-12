; *************************************
; Module::Tools
; 07-04-2026 / PB v6.30
; Peace^Testaware
; *************************************

DeclareModule	Tools

	#ID$			=	"26.4.7"
	#ID_NAME$	=	"Tools Module v"	+	#ID$

	#IX	=	4
	#IY	=	4

	#B_W	=	64
	#B_H	=	24
	
	#C_SHOW$	=	"👁"

	#RGB_EDIT	=	$D0FFFF
	#RGB_TEXT	=	$000000

	Global	RS_WPOS.SIZE
	Global	RS_SIZE.SIZE

	Declare.f	MinF(Min.f, Value.f)
	Declare.f	MaxF(Min.f, Value.f)
	Declare	Min(Min, Value)
	Declare	Max(Min, Value)
	Declare	Loop(Min, Max, Value)
	
	Declare$	StrTime(Time.q, Flags=0)
	Declare$	StrSize(Value.q, Flags=0)
	Declare$	StrVal(Value.q)
	
	Declare	GetTextSize(t$)
	Declare	TextSizeWidth()
	Declare	TextSizeHeight()

	Declare$	PasswordRequest(Title$, Text$, Password$, Button$="")
	Declare		InfoRequest(Title$, Text$, Button$="", Width=48, Flags=#SS_CENTER|#SS_SUNKEN)

	Declare	Browse(File$)

	Prototype	ProtoSHOpenFolderAndSelectItems(pidlFolder, cidl, apidl=0, dwFlags=0)	; Browse()

EndDeclareModule

Module	Tools
	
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
	
	Procedure.f	MinF(Min.f, Value.f)
		If	Value	>	Min
			ProcedureReturn	Min
		EndIf
		ProcedureReturn	Value
	EndProcedure
	Procedure.f	MaxF(Max.f, Value.f)
		If	Value	<	Max
			ProcedureReturn	Max
		EndIf
		ProcedureReturn	Value
	EndProcedure
	Procedure	Min(Min, Value)
		If	Value	>	Min
			ProcedureReturn	Min
		EndIf
		ProcedureReturn	Value
	EndProcedure
	Procedure	Max(Max, Value)
		If	Value	<	Max
			ProcedureReturn	Max
		EndIf
		ProcedureReturn	Value
	EndProcedure
	Procedure	Loop(Min, Max, Value)
		If	Value	<	Min
			ProcedureReturn	Max
		ElseIf	Value	>	Max
			ProcedureReturn	Min
		EndIf
		ProcedureReturn	Value
	EndProcedure

	Procedure$	StrTime(Time.q, Flags=0)

		; Milliseconds to String: HH:MM:SS[,TTT]

		Static	t$

		t$	=	RSet(Str(Time  / 3600000),		2, "0")	+	":"	+	; HH:
		  	 	RSet(Str((Time / 60000) % 60),2, "0")	+	":"	+	; MM:
		  	 	RSet(Str((Time / 1000)  % 60),2, "0")					; SS
		
		If	Flags
			t$	+	","	+	LSet(Str(Time % 1000), 3, "0")	; ,TTT
		EndIf

		ProcedureReturn	t$

		; 	Protected	t$=Space(64)
		; 	StrFromTimeInterval_(@t$, 64, Time, 1000)
		; 	ProcedureReturn	t$

	EndProcedure
	Procedure$	StrSize(Value.q, Flags=0)

		; Flags & 1 = KiB (1000)
		; Flags & 2 = No #.00

		Protected	t$, i$, nSize.d

		If	Flags	&	1	; ^1000
			If			Value	>=	1000000000000
				nSize	=	Value	/	1000000000000	:	t$	=	" TiB"	;Pow(1000,4)
			ElseIf	Value	>=	1000000000
				nSize	=	Value	/	1000000000		:	t$	=	" GiB"	;Pow(1000,3)
			ElseIf	Value	>=	1000000
				nSize	=	Value	/	1000000			:	t$	=	" MiB"	;Pow(1000,2)
			ElseIf	Value	>=	1000
				nSize	=	Value	/	1000				:	t$	=	" KiB"
			Else	; also negative size / no NbDecimals
				ProcedureReturn	FormatNumber(Value, 0)	+	" B"	;ytes"
			EndIf
		Else	; ^1024
			If			Value	>=	1099511627776
				nSize	=	Value	/	1099511627776	:	t$	=	" TB"	;Pow(1024,4)
			ElseIf	Value	>=	1073741824
				nSize	=	Value	/	1073741824		:	t$	=	" GB"	;Pow(1024,3)
			ElseIf	Value	>=	1048576
				nSize	=	Value	/	1048576			:	t$	=	" MB"	;Pow(1024,2)
			ElseIf	Value	>=	1024
				nSize	=	Value	/	1024				:	t$	=	" KB"
			Else	; also negative size / no NbDecimals
				ProcedureReturn	FormatNumber(Value, 0)	+	" B";ytes"
			EndIf
		EndIf

		i$	=	FormatNumber(nSize, 2)

		If	Flags	&	2	; no #.00?
			i$	=	RTrim(i$, "0")
			i$	=	RTrim(i$, ".")
		EndIf

		ProcedureReturn	i$ + t$

	EndProcedure
	Procedure$	StrVal(Value.q)
		ProcedureReturn	FormatNumber(Value, 0, ".", ".")
	EndProcedure

	Procedure	GetTextSize(t$)

		; global	->	RS_SIZE.SIZE
		; width	->	RS_SIZE\cx
		; height	->	RS_SIZE\cy

		Protected	*hDC	=	GetDC_(0)
		Protected	n, i, w, b
		
		b	=	CountString(t$, ";")
		
		ReplaceString(t$, "|", #LF$, #PB_String_InPlace)	; | = LF in Text
		ReplaceString(t$, ";", #LF$, #PB_String_InPlace)	; ; = LF in Buttons
		
		n	=	CountString(t$, #LF$)	+	1
		
		For	i	=	1	To	n
			w	=	Max(w, Len(StringField(t$, i, #LF$)))
		Next
		
		SelectObject_(*hDC, GetGadgetFont(#PB_Default))
		GetTextExtentPoint32_(*hDC, @t$, w, @RS_SIZE)
		
		RS_SIZE\cy	*	(n	-	b)	; height × lines - #LF in buttons

		ReleaseDC_(0, *hDC)

	EndProcedure
	Procedure	TextSizeWidth()
		ProcedureReturn	RS_SIZE\cx
	EndProcedure
	Procedure	TextSizeHeight()
		ProcedureReturn	RS_SIZE\cy
	EndProcedure

	Procedure$	PasswordRequest(Title$, Text$, Password$, Button$="")
		
		; Seperator for Buttons = "a;b;c;..."

		Protected	iW, gPass, gText, gOK, gAbort, gShow, iFlags, x, y, w, h
		Protected	bw, bh, tw, th, sw

		If	Len(Button$)	<	3	; =	""
			Button$	=	"Cancel;OK"
		EndIf

		If	Text$
			ReplaceString(Text$, "|", #LF$, #PB_String_InPlace)
			Text$	=	#LF$	+	Text$	+	#LF$
			GetTextSize(Text$)
			tw	=	TextSizeWidth()	+	2	*	48
			th	=	TextSizeHeight()	+	4
		EndIf
 
 		; min. buttonwidth / min. buttonheight
		ReplaceString(Button$, "|", #LF$, #PB_String_InPlace)	; Multiline?
		GetTextSize(Button$)
		bw	=	Max(#B_W, TextSizeWidth() + 12)
		bh	=	Max(#B_H, TextSizeHeight()+ 8)
		
		GetTextSize(#C_SHOW$)
		sw	=	TextSizeWidth()	+	12
		
		w	=	8	+	tw	+	8
		h	=	4	+	bh	+	4	+	bh	+	4	+	12
		If	th
			h	+	th	+	4
		EndIf
		
		w	=	Max(480, w)
		h	=	Max(64,  h)
		
		iFlags	=	#PB_Window_SystemMenu|#PB_Window_Invisible

		; *** Restore request-position ***
		If	RS_WPOS\cx	<=	0	Or	RS_WPOS\cy	<=	0
			iFlags	|	#PB_Window_ScreenCentered
		Else
			x	=	RS_WPOS\cx	-	w	/	2
			y	=	RS_WPOS\cy	-	h	/	2
		EndIf

		iW	=	OpenWindow(#PB_Any, x, y, w, h, Title$, iFlags)

		x	=	8
		y	=	8

		If	Text$
			gText	=	TextGadget(#PB_Any, x, y, w - 2 * x, th, Text$, #SS_CENTER|#SS_SUNKEN) 	:	y	+	GadgetHeight(gText)	+	4
			SetGadgetColor(gText, #PB_Gadget_BackColor, #White)
			SetGadgetColor(gText, #PB_Gadget_FrontColor,#Black)
		EndIf

		gPass	=	StringGadget(#PB_Any, x, y, w - 2 * x - sw - 2, bh, Password$, #PB_String_Password|#ES_CENTER)	:	x	+	GadgetWidth(gPass)	+	2
		SetGadgetColor(gPass, #PB_Gadget_BackColor, #RGB_EDIT)
		SetGadgetColor(gPass, #PB_Gadget_FrontColor,#RGB_TEXT)

		gShow	=	ButtonGadget(#PB_Any, x, y, sw, bh, #C_SHOW$, #PB_Button_Toggle)

		x	=	w	/	2	-	(bw	+	2)	:	y	+	bh	+	8

		gAbort	=	ButtonGadget(#PB_Any, x, y, bw, bh, StringField(Button$, 1, ";"), #PB_Button_MultiLine)	:	x	+	bw	+	4
		gOK		=	ButtonGadget(#PB_Any, x, y, bw, bh, StringField(Button$, 2, ";"), #PB_Button_MultiLine)	;:	x	+	bw	+	4

		AddKeyboardShortcut(iW, #PB_Shortcut_Escape,	#PB_Shortcut_Escape)	; Abort/Close
		AddKeyboardShortcut(iW, #PB_Shortcut_Return,	#PB_Shortcut_Return)	; Ok (Password)

		ShowWindow_(WindowID(iW), #SW_NORMAL)
		SetForegroundWindow_(WindowID(iW))
		StickyWindow(iW, #True)

		SetActiveGadget(gPass)	:	SendMessage_(GadgetID(gPass), #EM_SETSEL, $FFFFFF, $FFFFFF)

		Password$	=	#Null$

		Repeat
			Select	WaitWindowEvent()
				Case	#PB_Event_Gadget
					Select	EventGadget()
						Case	gOK
							Password$	=	GetGadgetText(gPass)
							Break
						Case	gShow
							SendMessage_(GadgetID(gPass), #EM_SETPASSWORDCHAR, 9679 * Bool(GetGadgetState(gShow)=0), 0)
							SetActiveGadget(gPass)
						Case	gAbort
							Break
					EndSelect
				Case	#PB_Event_Menu
					Select	EventMenu()
						Case	#PB_Shortcut_Return
							Password$	=	GetGadgetText(gPass)
							Break
						Case	#PB_Shortcut_Escape
							Break
					EndSelect
				Case	#PB_Event_CloseWindow
					Break
			EndSelect
		ForEver

		RemoveKeyboardShortcut(iW, #PB_Shortcut_Escape)
		RemoveKeyboardShortcut(iW, #PB_Shortcut_Return)

		RS_WPOS\cx	=	WindowX(iW)	+	WindowWidth(iW)	/	2
		RS_WPOS\cy	=	WindowY(iW)	+	WindowHeight(iW)	/	2

		CloseWindow(iW)

		ProcedureReturn	Password$

	EndProcedure
	Procedure	InfoRequest(Title$, Text$, Button$="", Width=48, Flags=#SS_CENTER|#SS_SUNKEN)

		;Button$	=	"Yes;No;Abort;Cancel;Retry;1;2;3"
		;Text$	=	"Frage? Wo im himmels willen sind die Gulasch-Kanonen|abgeblieben, heute ist Schlemmertag, verdammisch!|Go|GO|GOGOGO"

		Protected	iW, iFlags, iGadget, x, y, w, h, tw, th, bw, bh, i, n
		Protected	NewList	Button.Integer()

		Static	iRetVal

		If	Button$	=	""	:	Button$	=	"OK"	:	EndIf

		iRetVal	=	-1	; Default [Close]

		ReplaceString(Text$,		"|", #LF$, #PB_String_InPlace)
		ReplaceString(Button$,	"|", #LF$, #PB_String_InPlace)

		Text$	=	#LF$	+	Text$	+	#LF$
		GetTextSize(Text$)

		; min. textwidth / min. textheight
		tw	=	Max(264, TextSizeWidth() + 12)
		th	=	Max(48, TextSizeHeight())

		tw	+	Width	; Param Extrawidth?
		
		ReplaceString(Button$, "|", #LF$, #PB_String_InPlace)	; Multiline?
		GetTextSize(Button$)
		bw	=	Max(#B_W, TextSizeWidth() + 12)
		bh	=	Max(#B_H, TextSizeHeight()+ 8)

		n	=	CountString(Button$, ";")	+	1
		
		x	=	bw	*	n	+	(n	-	1)	*	#IX	; width of all buttons
		tw	=	Max(x, tw)	; adapt textwidth with all buttons

		w	=	tw	+	2	*	#IX
		h	=	th	+	bh	+	5	*	#IY
		
		iFlags	=	#PB_Window_SystemMenu|#PB_Window_Invisible

		; *** Restore request-position ***
		If	RS_WPOS\cx	<=	0	Or	RS_WPOS\cy	<=	0
			x	=	0
			y	=	0
			iFlags	|	#PB_Window_ScreenCentered
		Else
			x	=	RS_WPOS\cx	-	w	/	2
			y	=	RS_WPOS\cy	-	h	/	2
		EndIf

		iW	=	OpenWindow(#PB_Any, x, y, w, h, Title$, iFlags)

		; *** Textfield ***
		i	=	TextGadget(#PB_Any, #IX, #IY, tw, th, Text$, Flags)
		SetGadgetColor(i, #PB_Gadget_BackColor, #White)
		SetGadgetColor(i, #PB_Gadget_FrontColor,#Black)

		; *** Buttons ***
		x	=	(w - (n * bw + (n - 1) * #IX)) / 2
		y	=	th + 3 * #IY
		For	i	=	1	To	n
			AddElement(Button())
			Button()\i	=	ButtonGadget(#PB_Any, x, y, bw, bh, StringField(Button$, i, ";"), #PB_Button_MultiLine)
			x	+	bw	+	#IX
		Next

		AddKeyboardShortcut(iW, #PB_Shortcut_Escape,	#PB_Shortcut_Escape)	; Abort/Close

		ShowWindow_(WindowID(iW), #SW_NORMAL)
		SetForegroundWindow_(WindowID(iW))
		StickyWindow(iW, #True)

		; *** Main ***
		Repeat
			Select	WaitWindowEvent()
				Case	#PB_Event_Gadget
					iGadget	=	EventGadget()
					If	IsGadget(iGadget)	And	GadgetType(iGadget)	=	#PB_GadgetType_Button
						ForEach	Button()
							If	iGadget	=	Button()\i
								iRetVal	=	ListIndex(Button())
								Break	2
							EndIf
						Next
					EndIf
				Case	#PB_Event_Menu
					Select	EventMenu()
						Case	#PB_Shortcut_Escape
							Break
					EndSelect
				Case	#PB_Event_CloseWindow
					Break
				;Case	#WM_KEYDOWN
				;Select	EventwParam()
				;Case	#VK_ESCAPE	:	Break
				;EndSelect
			EndSelect
		ForEver

		ForEach	Button()
			FreeGadget(Button()\i)
		Next
		ClearList(Button())

		RemoveKeyboardShortcut(iW, #PB_Shortcut_Escape)

		RS_WPOS\cx	=	WindowX(iW)	+	WindowWidth(iW)	/	2
		RS_WPOS\cy	=	WindowY(iW)	+	WindowHeight(iW)	/	2

		CloseWindow(iW)

		ProcedureReturn	iRetVal

	EndProcedure
	
	Procedure	Browse(File$)
		
		; Return:	0 = Error

		If	File$	=	""	Or	FileSize(File$)	=	-1	; Error?
			ProcedureReturn	#Null
		EndIf

		CoInitialize_(#Null)

		Protected	iRetVal	=	-1
		Protected	*pidl.ITEMIDLIST	=	ILCreateFromPath_(File$)

		Static	SHOpenFolderAndSelectItems.ProtoSHOpenFolderAndSelectItems

		If	SHOpenFolderAndSelectItems	=	0
			If	OpenLibrary(0, "shell32.dll")
				SHOpenFolderAndSelectItems	=	GetFunction(0, "SHOpenFolderAndSelectItems")
			EndIf
		EndIf

		If *pidl
			iRetVal = SHOpenFolderAndSelectItems(*pidl, 0)
			ILFree_(*pidl)
		EndIf

		ProcedureReturn Bool(iRetVal=#S_OK)

	EndProcedure

EndModule
; IDE Options = PureBasic 6.30 (Windows - x86)
; CursorPosition = 327
; Folding = GAg
; SharedUCRT
; CompileSourceDirectory