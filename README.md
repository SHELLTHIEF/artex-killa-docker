# artex-killa-docker
A super MVP Docker container that runs ARTEX Killa with an Nginx gateway in front to handle TLS.

### Build & run
`docker build -t artex-killa .`

`docker run --rm -p 443:443 artex-killa`
