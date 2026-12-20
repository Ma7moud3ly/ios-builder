package ma7moud3ly.ios

interface Platform {
    val name: String
}

expect fun getPlatform(): Platform
