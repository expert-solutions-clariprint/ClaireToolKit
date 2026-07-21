// interface definition for module Pier
#ifndef CLAIREH_Pier
#define CLAIREH_Pier

  
extern CL_EXPORT void  Pier_set_db_Database1(Db_Database *db);
extern CL_EXPORT OID  Pier_get_module_string1(char *self);
extern CL_EXPORT OID  Pier_get_class_string1(char *module_name,char *self);
extern CL_EXPORT void  Harbor_api_http_handler6_Pier(Http_http_handler *req,char *http_method,char *app,char *version,char *module_name,char *class_name);
extern CL_EXPORT void  Harbor_api_http_handler7_Pier(Http_http_handler *req,char *http_method,char *app,char *version,char *module_name,char *class_name,char *obj_id);
extern CL_EXPORT void  Harbor_api_http_handler8_Pier(Http_http_handler *req,char *http_method,char *app,char *version,char *module_name,char *class_name,char *obj_id);
extern CL_EXPORT void  Harbor_api_http_handler9_Pier(Http_http_handler *req,char *http_method,char *app,char *version,char *module_name,char *class_name);
extern CL_EXPORT CL_INT  Pier_json_integer_I_integer1(CL_INT s);
extern CL_EXPORT CL_INT  Pier_json_integer_I_string1(char *s);
extern CL_EXPORT double  Pier_json_float_I_integer1(CL_INT s);
extern CL_EXPORT OID  Pier_json_float_I_integer1_(CL_INT g0087);
extern CL_EXPORT double  Pier_json_float_I_float1(double s);
extern CL_EXPORT OID  Pier_json_float_I_float1_(OID g0088);
extern CL_EXPORT double  Pier_json_float_I_string1(char *s);
extern CL_EXPORT OID  Pier_json_float_I_string1_(char *g0089);
extern CL_EXPORT ClaireBoolean * Pier_json_boolean_I_integer1(CL_INT s);
extern CL_EXPORT ClaireBoolean * Pier_json_boolean_I_boolean1(ClaireBoolean *s);
extern CL_EXPORT list * Pier_json_keys_table1(table *self);
extern CL_EXPORT void  Harbor_api_http_handler10_Pier(Http_http_handler *req,char *http_method,char *app,char *version,char *module_name,char *class_name,char *obj_id);
extern CL_EXPORT void  Pier_encode_any1(OID self);
extern CL_EXPORT void  Pier_encode_table1(table *self);
extern CL_EXPORT void  Pier_encode_boolean1(ClaireBoolean *self);
extern CL_EXPORT void  Pier_encode_port1(PortObject *self);
extern CL_EXPORT void  Pier_encode_class1(ClaireClass *self);
extern CL_EXPORT void  Pier_encode_module1(module *self);
extern CL_EXPORT void  Pier_encode_property1(property *prop,OID self);
extern CL_EXPORT void  Pier_encode_bag1(bag *self);
extern CL_EXPORT void  Pier_encode_object1(ClaireObject *self);

// namespace class for Pier 
class CL_EXPORT PierClass: public NameSpace {
public:

  global_variable * DB;
property * set_db;// Pier/"set_db"
property * get_module;// Pier/"get_module"
property * get_class;// Pier/"get_class"
property * encode;// Pier/"encode"
property * json_integer_I;// Pier/"json_integer!"
property * json_float_I;// Pier/"json_float!"
property * json_boolean_I;// Pier/"json_boolean!"
property * json_keys;// Pier/"json_keys"

// module definition 
 void metaLoad();};

extern CL_EXPORT PierClass Pier;

#endif

