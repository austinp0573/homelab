# darkhttpd

* `Dockerfile` for a scratch container build

* basic example `compose.yml`
    * (with the local `www/` (web assets dir) bind mounted)

### Usage

**Default run with bind mount:**

```bash
nerdctl run -d --rm -p 8080:8080 -v /path/to/site:/www:ro registry.example.com/owner/darkhttpd:1.17

```

**Override port or flags without touching `--entrypoint`:**

```bash
nerdctl run -d --rm -p 8803:8803 -v /path/to/site:/www:ro registry.example.com/owner/darkhttpd:1.17 \
  /www --port 8803 --index home.html

```

**Use as a base image for static assets:**

```dockerfile
FROM registry.example.com/owner/darkhttpd:1.17
COPY ./dist/ .

```

**Verify the built binary is static PIE before publishing:**

```bash
nerdctl build --target builder -t darkhttpd-builder .
nerdctl run --rm darkhttpd-builder readelf -h /darkhttpd | grep Type
nerdctl run --rm darkhttpd-builder readelf -l /darkhttpd | grep INTERP || echo "static binary confirmed"

```

Expected output: `Type: DYN (Position-Independent Executable file)` and no `INTERP` program header.

**`darkhttpd` use**

```sh
/ # darkhttpd --help
darkhttpd/1.17, copyright (c) 2003-2025 Emil Mikulic.
usage:	darkhttpd /path/to/wwwroot [flags]

flags:	--port number (default: 8080, or 80 if running as root)
		Specifies which port to listen on for connections.
		Pass 0 to let the system choose any free port for you.

	--addr ip (default: all)
		If multiple interfaces are present, specifies
		which one to bind the listening port to.

	--ipv6
		Listen on IPv6 address.

	--daemon (default: don't daemonize)
		Detach from the controlling terminal and run in the background.

	--pidfile filename (default: no pidfile)
		Write PID to the specified file. Note that if you are
		using --chroot, then the pidfile must be relative to,
		and inside the wwwroot.

	--maxconn number (default: system maximum)
		Specifies how many concurrent connections to accept.

	--log filename (default: stdout)
		Specifies which file to append the request log to.

	--syslog
		Use syslog for request log.

	--index filename (default: index.html)
		Default file to serve when a directory is requested.

	--no-listing
		Do not serve listing if directory is requested.

	--mimetypes filename (optional)
		Parses specified file for extension-MIME associations.

	--default-mimetype string (optional, default: application/octet-stream)
		Files with unknown extensions are served as this mimetype.

	--uid uid/uname, --gid gid/gname (default: don't privdrop)
		Drops privileges to given uid:gid after initialization.

	--chroot (default: don't chroot)
		Locks server into wwwroot directory for added security.

	--no-keepalive
		Disables HTTP Keep-Alive functionality.

	--single-file
		Only serve a single file provided as /path/to/file instead
		of a whole directory.

	--hide-dotfiles
		Don't serve dotfiles.

	--forward host url (default: don't forward)
		Web forward (301 redirect).
		Requests to the host are redirected to the corresponding url.
		The option may be specified multiple times, in which case
		the host is matched in order of appearance.

	--forward-all url (default: don't forward)
		Web forward (301 redirect).
		All requests are redirected to the corresponding url.

	--forward-https
		If the client requested HTTP, forward to HTTPS.
		This is useful if darkhttpd is behind a reverse proxy
		that supports SSL.

	--no-server-id
		Don't identify the server type in headers
		or directory listings.

	--timeout secs (default: 30)
		If a connection is idle for more than this many seconds,
		it will be closed. Set to zero to disable timeouts.

	--auth username:password
		Enable basic authentication. This is *INSECURE*: passwords
		are sent unencrypted over HTTP, plus the password is visible
		in ps(1) to other users on the system.

	--header 'Header: Value'
		Add a custom header to all responses.
		This option can be specified multiple times, in which case
		the headers are added in order of appearance.
```
