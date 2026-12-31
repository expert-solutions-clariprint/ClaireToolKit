// From WclSite, after claire -s 6 6 -qonerror -os 3 -cls -cm
// ./Darwin-*/WclSite -qonerror -eval 'begin(WclSite)' -f tests/login.cl -q
LOGIN_TEST_APP :: WebApp(siteBaseUrl = "/test/", siteLargePicture = "logo.png")
(CURRENT_WEB_SITE := LOGIN_TEST_APP)
(setenv("WCL_SESSION_PATH=/tmp"))
(setenv("WCL_SESSION_NAME=WCLTEST"))
(setenv("WCL_SESSION="))

[login_action() : string ->
    print_in_string(),
    draw_login_page(LOGIN_TEST_APP),
    let html := end_of_string(), marker := "action=\"", pos := find(html, marker)
    in (if (pos = 0) error("Missing login form"),
        let rest := substring(html, pos + length(marker), length(html))
        in substring(rest, 1, find(rest, "\"") - 1))]

(session_url())
(let sid := getenv("WCL_SESSION"), path := session_file(), action := login_action(),
     fresh := substring(action, 7, 32)
 in (if not(Wcl/wcl_handler_instance.Wcl/session_locked?) error("Expected session lock"),
     if (getenv("WCL_SESSION") != sid | session_file() != path)
         error("Login changed the locked session"),
     if (not(digit?(fresh)) | fresh = sid |
         action != ("/test/" /+ fresh /+ "/$LOGIN_TEST_APP/$LOGIN_TEST_APP/wcl_index.wcl"))
         error("Expected a fresh session in the form action"),
     set_login_url("/custom"),
     if (login_action() != "/custom") error("Custom login URL lost"),
     $["wclsitenologinindex"] := true,
     if (login_action() != "") error("Expected empty login action"),
     session_save(),
     if not(isfile?(path)) error("Original session not saved"),
     session_destroy(),
     unlink(path /+ ".lock"),
     printf("WclSite login session OK\n")))
