package com.example.exeed.security

/** Persistence boundary for the imported eApp token. */
interface TokenStore {
    fun saveToken(token: String)

    fun loadToken(): String?

    fun clearToken()
}
