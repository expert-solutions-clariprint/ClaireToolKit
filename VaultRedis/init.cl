
// init file for module RedisVault
// created Mon Feb 23 13:38:51 2026 by claire v3.7.8

(use_module("Vault"))
(use_module("Redis"))

VaultRedis :: module(
	uses = list(Core,Vault,Redis),
	made_of = list("model.cl"),
	source = "source",
	version = "v1.0.0")


(load(VaultRedis))
