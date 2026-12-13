/*
 * The plugin's own compiled source, and the reason the build headers beside
 * it are signed.
 *
 * libgit2's sources find git2_features.h and experimental.h, and mbedTLS
 * finds egit_mbedtls_config.h (MBEDTLS_CONFIG_FILE), through the manifest's
 * first include root, c_src. mob_dev's plugin signature covers the directory
 * of every compiled source but not include roots
 * (MobDev.Plugin.Sign.build_inputs/2), and egit's git.cpp is compiled from
 * the egit dependency, outside this package. Compiling this file puts c_src,
 * libgit2_sources.exs included, under the signature.
 *
 * It also checks that git2_features.h still gives the build HTTPS through
 * the backend each platform uses.
 */
#include "git2_features.h"

#if !defined(GIT_HTTPS)
#error "git2_features.h: GIT_HTTPS is not defined"
#endif

#if defined(__APPLE__) && !defined(GIT_SECURE_TRANSPORT)
#error "git2_features.h: iOS builds use SecureTransport"
#endif

#if defined(__ANDROID__) && !defined(GIT_MBEDTLS)
#error "git2_features.h: Android builds use mbedTLS"
#endif

/* ISO C wants a declaration in every translation unit. */
extern int mob_egit_build_checked;
