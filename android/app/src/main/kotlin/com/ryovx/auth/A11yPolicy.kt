package com.ryovx.auth

object A11yPolicy {
    const val OFFER_MS = 20_000L

    fun candidate(pkg: String?, own: String, viewId: String?, editable: Boolean, password: Boolean, otp: Boolean): Boolean =
        pkg != null && pkg != own && !viewId.isNullOrEmpty() && editable && !password && otp

    fun sameField(pkg: String?, viewId: String?, wantPkg: String, wantId: String?): Boolean =
        pkg == wantPkg && !wantId.isNullOrEmpty() && viewId == wantId

    fun fresh(now: Long, at: Long): Boolean = at in 0..now && now - at <= OFFER_MS
}
