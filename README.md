# ![Demo Agents Modernization pour Java]

# Getting started

You'll need Java 11 installed. On Windows, [jabba](https://github.com/Jabba-Team/jabba) is recommended to manage JDK versions.

## Install jabba (Windows only)

Run once in an **elevated** PowerShell session:

```powershell
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-Expression (
  Invoke-WebRequest https://github.com/Jabba-Team/jabba/raw/main/install.ps1 -UseBasicParsing
).Content
```

Then add jabba to your PATH permanently (run in any PowerShell session, no elevation needed):

```powershell
[Environment]::SetEnvironmentVariable(
  "PATH",
  "$env:USERPROFILE\.jabba\bin;" + [Environment]::GetEnvironmentVariable("PATH", "User"),
  "User"
)
```

Restart your terminal, then activate the required JDK:

```powershell
jabba use temurin@11
java -version  # should print 11.x
```

## Run the application

    ./gradlew bootRun

To test that it works, open a browser tab at http://localhost:8080/tags .  
Alternatively, you can run

    curl http://localhost:8080/tags

# Try it out with [Docker](https://www.docker.com/)

You'll need Docker installed.
	
    ./gradlew bootBuildImage --imageName spring-boot-realworld-example-app
    docker run -p 8081:8080 spring-boot-realworld-example-app

# Try it out with a RealWorld frontend

The entry point address of the backend API is at http://localhost:8080, **not** http://localhost:8080/api as some of the frontend documentation suggests.

# Run test

The repository contains a lot of test cases to cover both api test and repository test.

    ./gradlew test

# Code format

Use spotless for code format.

    ./gradlew spotlessJavaApply

# Help


