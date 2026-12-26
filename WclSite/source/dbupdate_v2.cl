// *********************************************************************
// *   Part 16: Création de user_session                               *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{16}) : void
->	if not(Dbo/check_table_exists(db,user_session))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(user_session) ?> (
	<?= Dbo/dbName(dbId) ?> serial primary key,
	<?= Dbo/dbName(sess_id) ?> char(32),
	<?= Dbo/dbName(sess_user) ?> integer REFERENCES <?= Dbo/dbName(WebUser) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	<?= Dbo/dbName(sess_ip) ?> varchar(40),
	<?= Dbo/dbName(sess_url) ?> varchar(255),
	<?= Dbo/dbName(sess_active?) ?> integer,
	<?= Dbo/dbName(sess_created) ?> timestamp,
	<?= Dbo/dbName(sess_accessed) ?> timestamp,
	<?= Dbo/dbName(sess_closed) ?> timestamp
	);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(user_session) ?> (
	<?= Dbo/dbName(dbId) ?> int(11) auto_increment primary key,
	<?= Dbo/dbName(sess_id) ?> char(32),
	<?= Dbo/dbName(sess_user) ?> integer,
	<?= Dbo/dbName(sess_ip) ?> varchar(40),
	<?= Dbo/dbName(sess_url) ?> varchar(255),
	<?= Dbo/dbName(sess_active?) ?> integer,
	<?= Dbo/dbName(sess_created) ?> datetime,
	<?= Dbo/dbName(sess_accessed) ?> datetime,
	<?= Dbo/dbName(sess_closed) ?> datetime
);
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 17: Ajout de WebUser::usrMultipleLogin                     *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{17}) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrMultipleLogin))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrMultipleLogin) ?> integer;
UPDATE <?= Dbo/dbName(WebUser) ?> SET <?= Dbo/dbName(usrMultipleLogin) ?>  = 0;
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrMultipleLogin) ?> int default 0;
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 18: Ajout de user_session::sess_locale                     *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{18}) : void
->	if not(Dbo/check_column_exists(db,user_session,sess_locale))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(user_session) ?> ADD COLUMN <?= Dbo/dbName(sess_locale) ?> char(2);
<? ),	{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(user_session) ?> ADD <?= Dbo/dbName(sess_locale) ?> char(2);
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 19: Ajout de ticket                                        *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{19}) : void
->	if not(Dbo/check_table_exists(db,ticket))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(ticket) ?> (
	<?= Dbo/dbName(dbId) ?> serial primary key,
	<?= Dbo/dbName(t_user) ?> integer NULL REFERENCES <?= Dbo/dbName(WebUser) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	<?= Dbo/dbName(t_org) ?> integer NULL REFERENCES <?= Dbo/dbName(WebOrganization) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	<?= Dbo/dbName(t_group) ?> integer NULL REFERENCES <?= Dbo/dbName(WebUserGroup) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	<?= Dbo/dbName(t_created) ?> timestamp,
	<?= Dbo/dbName(t_validity?) ?> integer,
	<?= Dbo/dbName(t_validity_start) ?> timestamp,
	<?= Dbo/dbName(t_validity_end) ?> timestamp,
	<?= Dbo/dbName(t_class) ?> varchar(255),
	<?= Dbo/dbName(t_key) ?> varchar(255),
	<?= Dbo/dbName(t_str) ?> varchar(255),
	<?= Dbo/dbName(t_int) ?> integer
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(ticket) ?> (
	<?= Dbo/dbName(dbId) ?>  int(11) auto_increment primary key,
	<?= Dbo/dbName(t_user) ?> integer,
	<?= Dbo/dbName(t_org) ?> integer,
	<?= Dbo/dbName(t_group) ?> integer,
	<?= Dbo/dbName(t_created) ?> datetime,
	<?= Dbo/dbName(t_validity?) ?> int,
	<?= Dbo/dbName(t_validity_start) ?> datetime,
	<?= Dbo/dbName(t_validity_end) ?> datetime,
	<?= Dbo/dbName(t_class) ?> varchar(255),
	<?= Dbo/dbName(t_key) ?> varchar(255),
	<?= Dbo/dbName(t_str) ?> varchar(255),
	<?= Dbo/dbName(t_int) ?> int
	);
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 20: Ajout de WebUserGroupLink                              *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{20}) : void
->	if not(Dbo/check_table_exists(db,WebUserGroupLink))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(WebUserGroupLink) ?> (
	<?= Dbo/dbName(dbId) ?> serial primary key,
	<?= Dbo/dbName(link_user) ?> integer NOT NULL REFERENCES <?= Dbo/dbName(WebUser) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	<?= Dbo/dbName(link_group) ?> integer NOT NULL REFERENCES <?= Dbo/dbName(WebUserGroup) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	UNIQUE (<?= Dbo/dbName(link_user) ?>, <?= Dbo/dbName(link_group) ?>)
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE IF NOT EXISTS <?=  Dbo/dbName(WebUserGroupLink) ?> (
	<?= Dbo/dbName(dbId) ?> int(11) auto_increment PRIMARY KEY,
	<?= Dbo/dbName(link_user) ?> int(11),
	<?= Dbo/dbName(link_group) ?> int(11),
	INDEX (<?= Dbo/dbName(link_user) ?>),
	INDEX (<?= Dbo/dbName(link_group) ?>),
	UNIQUE (<?= Dbo/dbName(link_user) ?>, <?= Dbo/dbName(link_group) ?>)
);
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 21: Ajout de WebUser::usrLocale                            *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{21}) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrLocale)) (
		Db/printInQuery(db),
		case db.Db/driverType (
			{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrLocale) ?> char(2);
ALTER TABLE  <?= Dbo/dbName(WebUser) ?> ALTER COLUMN <?= Dbo/dbName(usrLocale) ?> SET DEFAULT 'FR';
<? ),		{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrLocale) ?> char(2) default 'FR';
<? )), Db/endOfQuery(db))]



// *********************************************************************
// *   Part 22: Ajout de WebUserGroup::groupAbstract?                  *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{22}) : void
->	if not(Dbo/check_column_exists(db,WebUserGroup,groupAbstract?)) (
		Db/printInQuery(db),
		case db.Db/driverType (
			{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUserGroup) ?> ADD COLUMN <?= Dbo/dbName(groupAbstract?) ?> integer;
ALTER TABLE  <?= Dbo/dbName(WebUserGroup) ?> ALTER COLUMN <?= Dbo/dbName(groupAbstract?) ?> SET DEFAULT 0;
<? ),		{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUserGroup) ?> ADD <?= Dbo/dbName(groupAbstract?) ?> int(11) default 0;
<? )), Db/endOfQuery(db))]


// *********************************************************************
// *   Part 23: Ajout de WebOrganization::oGroup                       *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{23}) : void
->	if not(Dbo/check_column_exists(db,WebOrganization,oGroup)) (
		Db/printInQuery(db),
		case db.Db/driverType (
			{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebOrganization) ?> ADD COLUMN <?= Dbo/dbName(oGroup) ?> integer REFERENCES <?= Dbo/dbName(WebUserGroup) ?> (<?= Dbo/dbName(dbId) ?>) DEFERRABLE;
<? ),		{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebOrganization) ?> ADD <?= Dbo/dbName(oGroup) ?> int(11) default 0;
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 24: Création des groupes abstraits représentant les société*
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{24}) : void
->	for o in Dbo/dbLoad(db,WebOrganization) (
		let gr := WebUserGroup(groupAbstract? = true, groupTitle = o.oName)
		in (Dbo/dbCreate(db,gr),
			o.oGroup := gr,
			Dbo/dbUpdate(db,o,list(oGroup)),
			for u in get_users(o)
				Dbo/dbCreate(db,WebUserGroupLink(link_user = u, link_group = gr))))]

// *********************************************************************
// *   Part 25: MAJ du champ groupAbstract? pour les groupes existants *
// *********************************************************************
[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{25}) : void
->	if not(Dbo/check_column_exists(db,WebOrganization,oGroup)) (
		Db/printInQuery(db), ?>
UPDATE <?= Dbo/dbName(WebUserGroup) ?> 
SET <?= Dbo/dbName(groupAbstract?) ?> = 0
WHERE <?= Dbo/dbName(groupAbstract?) ?> IS NULL; <? ,
	Db/endOfQuery(db))]


// *********************************************************************
// *   Part 26: MAJ des groupes utilisateurs                           *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{26}) : void
->	for u in Dbo/dbLoad(db,WebUser,list(dbId,usrGroup)) (
		if (known?(usrGroup,u) & (Dbo/dbCount(db,WebUserGroupLink,list(tuple(link_user,u), tuple(link_group , u.usrGroup))) = 0))  
			(Dbo/dbCreate(db,WebUserGroupLink(link_user = u, link_group = u.usrGroup))))]

// *********************************************************************
// *   Part 27: Ajout WebUser::usrTimeZone                             *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{27}) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrTimeZone)) (
		Db/printInQuery(db),
		case db.Db/driverType (
			{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrTimeZone) ?> varchar(20);
ALTER TABLE  <?= Dbo/dbName(WebUser) ?> ALTER COLUMN <?= Dbo/dbName(usrTimeZone) ?> SET DEFAULT 'CET';
<? ),		{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrTimeZone) ?> varchar(20) default 'CET';
<? )), Db/endOfQuery(db))]


// *********************************************************************
// *   Part 28: Ajout WebCertificate                                   *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{28}) : void
->	if not(Dbo/check_table_exists(db,WebCertificate))
	(Db/printInQuery(db),
	case db.Db/driverType (
		{Db/PGSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(WebCertificate) ?> (
	<?= Dbo/dbName(dbId) ?> serial primary key,
	<?= Dbo/dbName(cUsage) ?> integer,
	<?= Dbo/dbName(cX509) ?> bytea,
	<?= Dbo/dbName(cPrivateKey) ?> bytea,
	<?= Dbo/dbName(cOrganization) ?> integer NULL REFERENCES <?= Dbo/dbName(WebOrganization) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE,
	<?= Dbo/dbName(cUser) ?> integer NULL REFERENCES <?= Dbo/dbName(WebUser) ?> (<?= Dbo/dbName(dbId) ?>) ON DELETE CASCADE DEFERRABLE
);
<? ),	{Db/MYSQL} ( ?>
CREATE TABLE <?=  Dbo/dbName(WebCertificate) ?> (
	<?= Dbo/dbName(dbId) ?>  int(11) auto_increment primary key,
	<?= Dbo/dbName(cUsage) ?> integer,
	<?= Dbo/dbName(cX509) ?> longblob,
	<?= Dbo/dbName(cPrivateKey) ?> longblob,
	<?= Dbo/dbName(cOrganization) ?> integer,
	<?= Dbo/dbName(cUser) ?> integer
	);
<? )), Db/endOfQuery(db))]


// *********************************************************************
// *   Part 29: Ajout WebUser::usrSignature                            *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{29}) : void
->	if not(Dbo/check_column_exists(db,WebUser,usrSignature)) (
		Db/printInQuery(db),
		case db.Db/driverType (
			{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD COLUMN <?= Dbo/dbName(usrSignature) ?> varchar(200);
<? ),		{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(WebUser) ?> ADD <?= Dbo/dbName(usrSignature) ?> varchar(200);
<? )), Db/endOfQuery(db))]


// *********************************************************************
// *   Part 30: Ajout ticket::t_info	                               *
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{30}) : void
->	if not(Dbo/check_column_exists(db,ticket,t_info)) (
		Db/printInQuery(db),
		case db.Db/driverType (
			{Db/PGSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(ticket) ?> ADD COLUMN <?= Dbo/dbName(t_info) ?> varchar(200);
<? ),		{Db/MYSQL} ( ?>
ALTER TABLE <?= Dbo/dbName(ticket) ?> ADD <?= Dbo/dbName(t_info) ?> varchar(200);
<? )), Db/endOfQuery(db))]

// *********************************************************************
// *   Part 31: Support ipv6
// *********************************************************************

[db_update_model(db:Db/Database,cat:{"WCLSITE"},vers:{31}) : void
->	Db/printInQuery(db), ?>
ALTER TABLE <?= Dbo/dbName(user_session) ?> MODIFY <?= Dbo/dbName(sess_ip) ?> varchar(40); <? ,
	Db/endOfQuery(db)]
