# demo-agent-modernization-java

This chart deploys the Java demo as one pod with a `ClusterIP` service on port
8080 and a persistent SQLite volume mounted at `/app/data`.

The `SecretProviderClass` uses the existing AKS Secrets Store CSI Driver and
Workload Identity to synchronize only the configured Key Vault object into the
release-named Kubernetes Secret. The application reads its `JWT_SECRET`
environment variable from that synchronized Secret. A rotated Key Vault value
updates the synchronized Secret, but this demo requires a pod restart before
an environment variable receives the new value.

Set all `REPLACE_WITH_*` values in `values-aks-demo.yaml` or provide explicit
runtime overrides. The image is rendered with both its Git tag and immutable
digest.
