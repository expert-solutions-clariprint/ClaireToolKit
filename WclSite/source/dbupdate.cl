//*********************************************************************
//* WclSite                                        Xavier Pechoultres *
//* dbupdate.cl                                                        *
//* Copyright (C) 2000 - 2003 xl. All Rights Reserved                 *
//*	$Date: 2014-07-10 15:12:30 +0200 (Jeu 10 jul 2014) $
//*	$Revision: 2133 $
//*********************************************************************


// *********************************************************************
// *  Table of contents                                                *
// *   Part 0: todo callback pour maj auto                             *
// *   Part 1: Création de WebUserGroup                                *
// *   Part 20: Ajout de WebUserGroupLink                              *
// *   Part 21: Ajout de WebUser::usrLocale                            *
// *   Part 22: Ajout de WebUserGroup::groupAbstract?                  *
// *   Part 23: Ajout de WebOrganization::oGroup                       *
// *   Part 24: Création des groupes abstraits représentant les société*
// *   Part 25: MAJ du champ groupAbstract? pour les groupes existants *
// *********************************************************************


// *********************************************************************
// *   Part 0: todo callback pour maj auto                             *
// *********************************************************************
/*
[get_dbupdate_keys(self:WebApp) : list[string] -> list()]

(abstract(get_dbupdate_keys))
*/
// *********************************************************************
// *   Part 1: Création de WebUserGroup                                *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{1}) : void
->	if not(Dbo/check_table_exists(db,WebUserGroup))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE t_WclSite_WebUserGroup (
	id serial PRIMARY KEY,
	WclSite_groupTitle varchar(200) default NULL
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE t_WclSite_WebUserGroup (
	id int(11) NOT NULL auto_increment,
	WclSite_groupTitle varchar(200) default NULL,
	PRIMARY KEY	(id)
) TYPE=MyISAM;
<? )),	Db/endOfQuery(db))]

// *********************************************************************
// *   Part 2: Création de WebOrganization                             *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{2}) : void
->	if not(Dbo/check_table_exists(db,WebOrganization))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE t_WclSite_WebOrganization (
	id serial PRIMARY KEY,
	WclSite_oName varchar(255) NOT NULL default '',
	WclSite_oIsdn varchar(255) default NULL,
	WclSite_oAdresses bytea,
	WclSite_oBillingAdress varchar(255) default NULL,
	WclSite_oCommandAdress varchar(255) default NULL,
	WclSite_oPhones bytea,
	WclSite_oFaxes bytea,
	WclSite_oWeb varchar(255) default NULL,
	WclSite_oBillingEmail varchar(255) default NULL,
	WclSite_oBillingUrl varchar(255) default NULL,
	WclSite_oCommandEmail varchar(255) default NULL,
	WclSite_oCommandUrl varchar(255) default NULL,
	WclSite_oCountry char(2) default 'FR',
	WclSite_oCurrency char(3) default 'EUR',
	UNIQUE (WclSite_oName)
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE t_WclSite_WebOrganization (
	id int(11) NOT NULL auto_increment,
	WclSite_oName varchar(255) NOT NULL default '',
	WclSite_oIsdn varchar(255) default NULL,
	WclSite_oAdresses blob,
	WclSite_oBillingAdress varchar(255) default NULL,
	WclSite_oCommandAdress varchar(255) default NULL,
	WclSite_oPhones blob,
	WclSite_oFaxes blob,
	WclSite_oWeb varchar(255) default NULL,
	WclSite_oBillingEmail varchar(255) default NULL,
	WclSite_oBillingUrl varchar(255) default NULL,
	WclSite_oCommandEmail varchar(255) default NULL,
	WclSite_oCommandUrl varchar(255) default NULL,
	WclSite_oCountry char(2) default 'FR',
	PRIMARY KEY	(id),
	UNIQUE KEY WclSite_oName (WclSite_oName)
) TYPE=MyISAM;
<? )),	Db/endOfQuery(db))]

// *********************************************************************
// *   Part 3: Création de WebUser                                     *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{3}) : void
->	if not(Dbo/check_table_exists(db,WebUser))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE t_WclSite_WebUser (
	id serial PRIMARY KEY,
	WclSite_usrLogin varchar(200) default NULL,
	WclSite_usrPassword varchar(200) default NULL,
	<?= Dbo/dbName(usrSecurePassword) ?> VARCHAR(32),
	WclSite_usrFullName varchar(200) default NULL,
	WclSite_usrGroup integer REFERENCES t_WclSite_WebUserGroup (id) DEFERRABLE,
	WclSite_usrLastLogin timestamp default NULL,
	WclSite_usrLoginAttemp integer default NULL,
	WclSite_usrLocked integer default 0,
	WclSite_usrLockedInfo varchar(200) default NULL,
	WclSite_usrLanguage integer default NULL,
	WclSite_usrSuperUser_ask integer default NULL,
	WclSite_usrMail varchar(255) default NULL,
	WclSite_usrTitle varchar(10) default '',
	WclSite_usrFunction varchar(255) NOT NULL default '',
	WclSite_usrOrganization integer REFERENCES t_WclSite_WebOrganization (id) DEFERRABLE,
	WclSite_usrPrivateKey bytea,
	WclSite_usrCertificate bytea,
	WclSite_usrPhones bytea,
	WclSite_usrFaxes bytea,
	WclSite_usrAdresses bytea,
	WclSite_usrWeb varchar(100) NOT NULL default '',
	WclSite_usrDefaultApp varchar(100),
	WclSite_usrLocale char(2) default 'FR'
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE t_WclSite_WebUser (
	id int(11) NOT NULL auto_increment,
	WclSite_usrLogin varchar(200) default NULL,
	WclSite_usrPassword varchar(200) default NULL,
	<?= Dbo/dbName(usrSecurePassword) ?> VARCHAR(32),
	WclSite_usrFullName varchar(200) default NULL,
	WclSite_usrGroup int(11) default NULL,
	WclSite_usrLastLogin datetime default NULL,
	WclSite_usrLoginAttemp int(11) default NULL,
	WclSite_usrLocked int(11) default 0,
	WclSite_usrLockedInfo varchar(200) default NULL,
	WclSite_usrLanguage int(11) default NULL,
	WclSite_usrSuperUser_ask int(11) default NULL,
	WclSite_usrMail varchar(255) default NULL,
	WclSite_usrTitle varchar(10) default '',
	WclSite_usrFunction varchar(255) NOT NULL default '',
	WclSite_usrOrganization int(11) default NULL,
	WclSite_usrPrivateKey blob,
	WclSite_usrCertificate blob,
	WclSite_usrPhones blob,
	WclSite_usrFaxes blob,
	WclSite_usrAdresses blob,
	WclSite_usrWeb varchar(100) NOT NULL default '',
	WclSite_usrDefaultApp varchar(100),
	WclSite_usrLocale char(2) default 'FR',
	PRIMARY KEY  (id)
) TYPE=MyISAM;
<? )),	Db/endOfQuery(db),
		let admin_pass := getenv("WCLSITE_ADMIN_PASSWORD")
		in (if (length(admin_pass) = 0)
				(admin_pass := generate_password(16),
				printf(stderr, "**** WclSite: generated initial root password: ~A\n", admin_pass)),
			let admin := WebUser(	usrFullName = "superadmin",
									usrLogin = "root",
									usrSuperUser? = true)
			in (//[0] creating default super admin user root (no default password),
				Dbo/dbCreate(db,admin,list(usrFullName,usrLogin,usrSuperUser?)),
				Dbo/dbUpdatePassword(db,admin,admin_pass),
				admin.usrPassword := "",
				Dbo/dbUpdate(db,admin,list(usrPassword)))))]


// *********************************************************************
// *   Part 4: Création de MenuGroupPermission                         *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{4}) : void
->	if not(Dbo/check_table_exists(db,MenuGroupPermission))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE t_WclSite_MenuGroupPermission (
	id serial PRIMARY KEY,
	WclSite_permGroup integer default NULL,
	WclSite_permMenu varchar(200) default NULL,
	WclSite_permRead integer default NULL,
	WclSite_permModify integer default NULL,
	WclSite_permDelete integer default NULL,
	WclSite_permCreate integer default NULL,
	WclSite_permSite varchar(255) default NULL
);<? ),	{Db/MYSQL} ( ?>
CREATE TABLE t_WclSite_MenuGroupPermission (
	id int(11) NOT NULL auto_increment,
	WclSite_permGroup int(11) default NULL,
	WclSite_permMenu varchar(200) default NULL,
	WclSite_permRead int(11) default NULL,
	WclSite_permModify int(11) default NULL,
	WclSite_permDelete int(11) default NULL,
	WclSite_permCreate int(11) default NULL,
	WclSite_permSite varchar(255) default NULL,
	PRIMARY KEY	(id),
	INDEX (id)
) TYPE=MyISAM;
<? )),	Db/endOfQuery(db))]

// *********************************************************************
// *   Part 5: Création de WebCurrency                                 *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{5}) : void
->	if not(Dbo/check_table_exists(db,WebCurrency))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE t_WclSite_WebCurrency (
	id serial PRIMARY KEY,
	WclSite_curIsoCode char(3) NOT NULL default 'XXX',
	WclSite_curEuroParity float8 NOT NULL default 1,
	WclSite_curSymbol varchar(20) default NULL,
	WclSite_curName varchar(255) default NULL,
	UNIQUE (WclSite_curIsoCode)
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE t_WclSite_WebCurrency (
	id int(11) NOT NULL auto_increment,
	WclSite_curIsoCode char(3) NOT NULL default 'XXX',
	WclSite_curEuroParity double NOT NULL default '1',
	WclSite_curSymbol varchar(20) default NULL,
	WclSite_curName varchar(255) default NULL,
	PRIMARY KEY (id)
) TYPE=MyISAM;
<? )),	Db/endOfQuery(db))]

// *********************************************************************
// *   Part 6: Création de WebOption                                   *
// *********************************************************************
[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{6}) : void
->	if not(Dbo/check_table_exists(db,WebOption))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE t_WclSite_WebOption (
	id serial PRIMARY KEY,
	WclSite_optCategorie varchar(200) default NULL,
	WclSite_optName varchar(200) default NULL,
	WclSite_optValue bytea,
	UNIQUE (WclSite_optCategorie,WclSite_optName)
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE t_WclSite_WebOption (
	id int(11) NOT NULL auto_increment,
	WclSite_optCategorie varchar(200) default NULL,
	WclSite_optName varchar(200) default NULL,
	WclSite_optValue longblob,
	PRIMARY KEY  (id)
) TYPE=MyISAM;
<? )),	Db/endOfQuery(db))]

// *********************************************************************
// *   Part 7: Ajout de WebUser::usrSessionId                          *
// *********************************************************************
[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{7}) : void
->	none]
/*	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrSessionId) ?> varchar(26);
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrSessionId) ?> varchar(26); <? )),
	Db/endOfQuery(db))] */

// *********************************************************************
// *   Part 8: Ajout de WebUser::usrSessionDate                        *
// *********************************************************************
[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{8}) : void
-> none]
/* (Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrSessionDate) ?>	TIMESTAMP;
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrSessionDate) ?> DATETIME; <? )),
	Db/endOfQuery(db))] */


// *********************************************************************
// *   Part 9: Ajout de WebUser::usrSessionLastUrl                     *
// *********************************************************************
[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{9}) : void
->	none]
 /* (Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrSessionLastUrl) ?>	varchar(255);
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrSessionLastUrl) ?>	varchar(255); <? )),
	Db/endOfQuery(db))] */

// *********************************************************************
// *   Part 10: Ajout de WebUser::usrLockedKey                         *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{10}) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrLockedKey))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrLockedKey) ?> varchar(26);
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrLockedKey) ?> varchar(26); <? )),
	Db/endOfQuery(db))]

// *********************************************************************
// *   Part 11: Maj de WebUser:: usrPhones,usrFaxes,usrAdresses        *
// *********************************************************************

[private/db_need_usrPhones(db:Db/Database) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrPhones))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrPhones) ?> bytea;
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrFaxes) ?> bytea;
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrAdresses) ?> bytea;
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrPhones) ?> blob;<? , 
					Db/endOfQuery(db), Db/printInQuery(db), ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrFaxes) ?> blob;<? , 
					Db/endOfQuery(db), Db/printInQuery(db), ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrAdresses) ?> blob;
<? )), Db/endOfQuery(db))]


[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{11}) : void
->	db_need_usrPhones(db),
	for i in Dbo/dbLoad(db,WebUser,list(usrPhones,usrFaxes,usrAdresses))
		Dbo/dbUpdate(db,i,list(usrPhones,usrFaxes,usrAdresses))]

// *********************************************************************
// *   Part 12: Maj de WebOrganization:: oPhones,oFaxes,oAdresses      *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{12}) : void
->	for i in Dbo/dbLoad(db,WebOrganization,list(oPhones,oFaxes,oAdresses))
		Dbo/dbUpdate(db,i,list(oPhones,oFaxes,oAdresses))]

// *********************************************************************
// *   Part 13: Ajout de WebOrganization::oEmails                      *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{13}) : void
->	if not(Dbo/check_column_exists(db,WebOrganization,oEmails))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebOrganization) ?> ADD COLUMN <?= Dbo/dbName(oEmails) ?> bytea;
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebOrganization) ?> ADD <?= Dbo/dbName(oEmails) ?> blob;
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 14: Ajout de WebUser::usrSecurePassword                    *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{14}) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrSecurePassword))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrSecurePassword) ?> VARCHAR(32);
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD  <?= Dbo/dbName(usrSecurePassword) ?> VARCHAR(32);
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 15: Maj de WebUser::usrSecurePassword                      *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{15}) : void
->	if Dbo/check_column_exists(db,WebUser,usrPassword)
	for i in Dbo/dbLoad(db, WebUser,list(usrPassword))
	 	(if (known?(usrPassword,i) & i.usrPassword != "") Dbo/dbUpdatePassword(db,i,i.usrPassword))]

