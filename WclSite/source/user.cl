//*********************************************************************
//* WclSite                                        Xavier Pechoultres *
//* monnaie.wcl                                                       *
//* Copyright (C) 2000 - 2003 xl. All Rights Reserved                 *
//*	$Date: 2010-09-21 16:01:26 +0200 (Mar 21 sep 2010) $
//*	$Revision: 2053 $
//*********************************************************************


// *********************************************************************
// *  Table of contents                                                *
// *   Part 1: *                                                       *
// *********************************************************************



//---------------------------------------------------------------------------
//	O. PREDEFINITIONS
//---------------------------------------------------------------------------
WebUserGroup <: object
WebUser <: object
WebOrganization <: ephemeral_object

WebUserGroupLink <: object 


//---------------------------------------------------------------------------
//	O.	EXCEPTIONS
//---------------------------------------------------------------------------
WebUserError <: exception()

WebUserMaxAttempError <: WebUserError()
WebUserUnknownUser <: WebUserError()
WebUserBadPassword <: WebUserError()
WebUserLocked <: WebUserError()
WebUserUnknownDatabase <: WebUserError()
// WebUserUnknownDatabase <: WebUserError()

//---------------------------------------------------------------------------
//	1. PERMISSIONS
//---------------------------------------------------------------------------

// prédifinition des property pour Dbo
permGroup 	:: Dbo/dbProperty()
permMenu 	:: Dbo/dbProperty()
permRead 	:: Dbo/dbProperty()
permModify 	:: Dbo/dbProperty()
permDelete 	:: Dbo/dbProperty()
permCreate 	:: Dbo/dbProperty()
permSite 	:: Dbo/dbProperty()

// Droits groupes/menu/site
MenuGroupPermission <: ephemeral_object(
		dbId:integer,
		permGroup:WebUserGroup,		// groupe concerné
		permMenu:string,			// menu concerné
		permSite:string,			// site concerné
		permRead:boolean = false,			// lecture ? 
		permModify:boolean = false,			// modification ?
		permDelete:boolean = false,			// suppression ?
		permCreate:boolean = false)			// create ??

[Dbo/dbStore?(c:{MenuGroupPermission}) : boolean -> true]

//---------------------------------------------------------------------------
//	2. GROUPES
//---------------------------------------------------------------------------

groupTitle 	:: Dbo/dbProperty()
groupAbstract? :: Dbo/dbProperty()

//
WebUserGroup <: object(
			dbId:integer,
			groupTitle:string = "",
			groupAbstract?:boolean = true
			)

[Dbo/dbStore?(c:{WebUserGroup}) : boolean -> true]
[getInfo(self:WebUserGroup) : string -> self.groupTitle]


//---------------------------------------------------------------------------
//	3.	UTILISATEURS
//---------------------------------------------------------------------------

oName		:: Dbo/dbProperty()
oIsdn 		:: Dbo/dbProperty()
oAdresses 	:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
oBillingAdress 	:: Dbo/dbProperty()
oBillingEmail 	:: Dbo/dbProperty()
oBillingUrl 		:: Dbo/dbProperty()
oCommandAdress 	:: Dbo/dbProperty()
oCommandEmail 	:: Dbo/dbProperty()
oCommandUrl 	:: Dbo/dbProperty()
oPhones 		:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
oFaxes 		:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
oEmails		:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
oWeb		:: Dbo/dbProperty()
oCountry	:: Dbo/dbProperty()
oGroup		:: Dbo/dbProperty()

WebOrganization <: ephemeral_object(
			dbId:integer,
			oName:string = "",
			oIsdn:string = "",
			oCountry:string = "",
			oAdresses:list[string],
			oBillingAdress:string = "",
			oBillingEmail:string = "",
			oBillingUrl:string = "",
			oCommandAdress:string = "",
			oCommandEmail:string = "",
			oCommandUrl:string = "",
			oPhones:list[string],
			oFaxes:list[string],
			oEmails:list[string],
			oGroup:WebUserGroup,

			oPrivateKey:port,
			oPublicKey:port,
			oCertificate:port,
			oWeb:string = ""
			)
			
[Dbo/dbStore?(c:{WebOrganization}) : boolean -> true]
[getInfo(self:WebOrganization) : string -> self.oName /+ "(" /+ self.oIsdn /+ ")" ]

[button_organization_identity(org_id:integer) : void
-> ( ?><input type=button onclick="javascript:window.open('<?= url(POPUPMENU_ORGANIZATION) ?>?id=<?= org_id ?>','identite','width=350px, height=350px, menubar=no, toolbar=no, status=no,resizable=yes, scrollbars=yes');" value="<?== translate("identité complète") ?>"><? )]

[billing_emails(self:WebOrganization) : list[tuple(string,table)]
->	let res := list<tuple(string,table)>()
	in (when emails := get(oBillingEmail,self)
		in (for em in explode(emails,";")
				let vals := explode(em,"?"),
					t := make_table(string,string,"")
				in (if (length(vals)= 2)
						for r in explode(vals[2],"&") 
							let b := explode(r,"=") 
							in (if (length(r) > 2) (t[url_decode(b[1])] := b[2])),
					res add tuple(vals[1],t))),
		res)]

[command_emails(self:WebOrganization) : list[tuple(string,table)]
->	let res := list<tuple(string,table)>()
	in (when emails := get(oCommandEmail,self)
		in (for em in explode(emails,";")
				let vals := explode(em,"?"),
					t := make_table(string,string,"")
				in (if (length(vals)= 2)
						for r in explode(vals[2],"&") 
							let b := explode(r,"=") 
							in (if (length(r) > 2) (t[url_decode(b[1])] := b[2])),
					res add tuple(vals[1],t))),
		res)]
		



usrLogin 		:: Dbo/dbProperty()
usrPassword 	:: Dbo/dbProperty()
usrFullName 	:: Dbo/dbProperty()
usrGroup 		:: Dbo/dbProperty()
usrLastLogin 	:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_TIMESTAMP)
usrLoginAttemp	:: Dbo/dbProperty()

usrLocked 		:: Dbo/dbProperty()
usrLockedInfo 	:: Dbo/dbProperty()

usrLanguage 	:: Dbo/dbProperty()
usrLocale 	:: Dbo/dbProperty() //<sb> +
usrMail 		:: Dbo/dbProperty()
usrSuperUser? 	:: Dbo/dbProperty()
usrOrganization	:: Dbo/dbProperty()
usrTitle		:: Dbo/dbProperty()
usrFunction		:: Dbo/dbProperty()

usrPrivateKey	:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
usrCertificate	:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)

usrPhones		:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
usrFaxes		:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
usrAdresses		:: Dbo/dbProperty(Dbo/dbSqlType = Db/SQL_BLOB)
usrWeb			:: Dbo/dbProperty()
usrDefaultApp	:: Dbo/dbProperty()

usrLockedKey	:: Dbo/dbProperty()

usrSecurePassword	:: Dbo/dbProperty(Dbo/password? = true)

usrMultipleLogin	:: Dbo/dbProperty()
usrTimeZone	:: Dbo/dbProperty()
usrSignature :: Dbo/dbProperty()

// WebUser == Utilisateur identifié
WebUser <: object(
			dbId:integer,
						
			usrFullName:string = "",
			usrTitle:string = "",
			usrFunction:string = "",
			usrSignature:string = "",

			usrOrganization:WebOrganization,
			
			usrGroup:WebUserGroup,
			usrLanguage:WebLangue,
			usrLocale:string, //<sb>  +
			
			usrLogin:string = "",		// user login
			usrPassword:string = "",	// DEPRECATED legacy column, never store clear-text passwords here
			usrSecurePassword:string,

			usrLastLogin:float,
			usrLoginAttemp:integer = 0,
			usrMultipleLogin:boolean = false,

			usrLocked:boolean = false,
			usrLockedInfo:string = "",
			usrLockedKey:string,

			usrSuperUser?:boolean = false,

			usrPrivateKey:port,
			usrPublicKey:port,
			usrCertificate:port,
						
			usrMail:string = "",
			usrPhones:list[string],
			usrFaxes:list[string],
			usrAdresses:list[string],
			usrWeb:string = "",
			usrDefaultApp:string = "",
			
			usrTimeZone:string = "CET"
			)

[Dbo/dbStore?(c:{WebUser}) : boolean -> true]
[getInfo(self:WebUser) : string ->
	if (self.usrFullName != "") self.usrFullName else 
	"(" /+ self.usrLogin /+ ")"]

// renvoie l'utilisateur courant
[get_user() : (WebUser  U {unknown})
->	if unknown?(CURRENT_USER) get_user(getenv("WCL_SESSION")),
	CURRENT_USER]

[Dbo/dbPrint(db:Db/Database, self:{usrCertificate},obj:WebUser,p:port) : void
-> freadwrite(obj.usrCertificate,p)]

[Dbo/value!(db:Db/Database, self:{usrCertificate},obj:WebUser,p:port) : port
->	//[3] Dbo/value!(db:Db/Database, self:{usrCertificate},obj:WebUser,p:port),
	let new_p := port!() in (freadwrite(p,new_p), new_p)]

[Dbo/dbPrint(db:Db/Database, self:{usrPrivateKey},obj:WebUser,p:port) : void
-> freadwrite(obj.usrPrivateKey,p)]

[Dbo/value!(db:Db/Database, self:{usrPrivateKey},obj:WebUser,p:port) : port
->	//[3] Dbo/value!(db:Db/Database, self:{usrPrivateKey},obj:WebUser,p:port),
	let new_p := port!()
	in (freadwrite(p,new_p),
		new_p)]


[Dbo/value!(db:Db/Database, self:{usrPhones,usrFaxes,usrAdresses},obj:WebUser,p:port) : list[string]
->	//[3] Dbo/value!(db:Db/Database, self:{~S},obj:WebUser,p:port), // self,
	let c := fread(p, 2)
	in (if (c != "SL") 
			let new_p := port!()
			in (if (c != Serialize/VERSION_HEADER)
					fwrite(Serialize/VERSION_HEADER, new_p),
				fwrite(c, new_p),
				freadwrite(p,new_p), 
				unserialize(new_p) as list[string])
		else
			let new_p := port!()
			in (fwrite(c, new_p), freadwrite(p,new_p), Dbo/extract_string_list(new_p)))]

[Dbo/value!(db:Db/Database, self:{oPhones,oFaxes,oEmails,oAdresses},obj:WebOrganization,p:port) : list[string]
->
	let c := fread(p, 2)
	in (if (c != "SL")
			let new_p := port!()
			in (if (c != Serialize/VERSION_HEADER)
					fwrite(Serialize/VERSION_HEADER, new_p),
				fwrite(c, new_p),
				freadwrite(p,new_p), 
				unserialize(new_p) as list[string])
		else
			let new_p := port!()
			in (fwrite(c, new_p), freadwrite(p,new_p), Dbo/extract_string_list(new_p)))]

link_user 	:: Dbo/dbProperty()
link_group 	:: Dbo/dbProperty()

WebUserGroupLink <: object(
		dbId:integer,
		link_user:WebUser,
		link_group:WebUserGroup)

[Dbo/dbStore?(c:{WebUserGroupLink}) : boolean -> true]


