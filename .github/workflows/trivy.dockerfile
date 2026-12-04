# Pin inmutable de Trivy para ci-simple.yml (GHSA-69fq-xp46-6x23: nunca :latest).
# Dependabot (ecosistema docker, directory /.github/workflows) mantiene version+digest.
FROM docker.io/aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36
