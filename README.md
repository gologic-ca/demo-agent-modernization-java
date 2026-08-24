# Demo Agents Modernization pour Java

## Requirements

### JAVA 

* Java 11 installed.
* Java 21 installed.

### JABBA - Java Version Manager
On Windows, [jabba](https://github.com/Jabba-Team/jabba) is recommended to manage JDK versions.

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

### GitHub & GitHub Copilot CLI

* Install github cli
    * Windows `winget install --id GitHub.cli`
    * NPM `...`

* Install github copilot cli
    * Windows `winget install --id GitHub.cli`
    * NPM `npm install -g @github/copilot`

## Execute GitHub Copilot Agent migration

* Execute `copilot --allow-all`
* Run `/agents`
* Select `Orchestrator`
* Tap `Migrate`
* It takes 45min to migrate all the application to stable versions and dockerize it

## Run the application

    ./gradlew bootRun

To test that it works, open a browser tab at http://localhost:8080/tags .  
Alternatively, you can run

    curl http://localhost:8080/tags

## Try it out with a RealWorld frontend

The entry point address of the backend API is at http://localhost:8080/articles.
