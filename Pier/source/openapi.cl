

/*
    OpenAPI Specification
    https://spec.openapis.org/oas/v3.1.0#openapi-object
*/

[openapi_root() : table
->  let x := Json/table!()
    in (x["openapi"] := "3.1.0",
        x["info"] := Json/table!(
            ["title"] := "Pier API",
            ["version"] := "1.0.0",
            ["description"] := "API for managing objects in Pier",
            /*["contact"] := Json/table!(
                ["name"] := "Pier Team",
                ["email"] := "
            */

OpenAPI <: ephermeral_object(
    title:string,   // REQUIRED. The title of the API.
    version:string,
    summary:string = "",
    description:string = "",
    termsOfService:string = "",
    contact:any,
    license:any)

title 	string 	
summary 	string 	
description 	string 	A description of the API. [CommonMark] syntax MAY be used for rich text representation.
termsOfService 	string 	A URI for the Terms of Service for the API. This MUST be in the form of a URI.
contact 	Contact Object 	The contact information for the exposed API.
license 	License Object 	The license information for the exposed API.
version 	string 	REQUIRED. The version of the OpenAPI document (which is distinct from the OpenAPI Specification version or the version of the API being described or the version of the OpenAPI Description).
