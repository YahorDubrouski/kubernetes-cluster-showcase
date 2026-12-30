# Application image

[Back to README](../README.md)

The application repository stays unchanged. The image is built from this repository and published to the personal Docker Hub account `yahordubrouskipersonal`.

Clone AIDesk Mini if it is not already on the machine. Clone it outside this repository:

```bash
git clone https://github.com/YahorDubrouski/aidesk-mini.git /tmp/aidesk-mini
```

Then set the paths. `APP_SRC` is the cloned application. `BUILD_DIR` is a temporary copy used only as Docker build context `app`. It is not committed to git.

```bash
APP_SRC=/tmp/aidesk-mini
BUILD_DIR=/tmp/aidesk-mini-build
```

If the repository is already cloned elsewhere, point `APP_SRC` to that directory.

Confirm the login before push:

```bash
docker info | grep Username
```

The output must be `Username: yahordubrouskipersonal`.

## Prepare BUILD_DIR

Create an empty temporary directory:

```bash
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
```

Copy the application into it. The trailing slash on `"$APP_SRC"/` copies the contents of the project, not the project folder itself.

```bash
rsync -a --delete \
  --exclude '.env' \
  --exclude '.git' \
  --exclude 'vendor' \
  --exclude 'node_modules' \
  --exclude 'storage/logs' \
  --exclude 'bootstrap/cache/*.php' \
  "$APP_SRC"/ \
  "$BUILD_DIR"/
```

What each exclude does:

- `.env`: secrets stay out of the image
- `.git`: repository history is not needed
- `vendor`: Composer installs PHP packages inside the image
- `node_modules`: npm installs frontend packages inside the image
- `storage/logs`: local logs are not needed
- `bootstrap/cache/*.php`: cached package lists from the host would break a `--no-dev` build

Check that the copy is ready:

```bash
test -f "$BUILD_DIR/artisan" && echo "artisan found"
test ! -f "$BUILD_DIR/.env" && echo ".env excluded"
ls "$BUILD_DIR"
```

`artisan` must be present. `.env` must be absent. After that, `BUILD_DIR` can be passed to Docker:

```bash
--build-context app="$BUILD_DIR"
```

Build, run, and check liveness. `--build-context app="$BUILD_DIR"` is what defines the name `app` used by `COPY --from=app` in the Dockerfile:

```bash
docker build \
  -t yahordubrouskipersonal/aidesk-mini:1.0.0 \
  -f docker/aidesk/Dockerfile \
  --build-context app="$BUILD_DIR" \
  docker/aidesk

docker run --rm -d --name aidesk-iter2 -p 8080:80 \
  -e APP_KEY="base64:$(openssl rand -base64 32)" \
  -e APP_ENV=production \
  -e APP_DEBUG=false \
  -e OPENAI_FAKE=true \
  -e LOG_CHANNEL=stderr \
  yahordubrouskipersonal/aidesk-mini:1.0.0

curl -sS http://127.0.0.1:8080/api/health/live
docker stop aidesk-iter2
```

Publish and pull the same tag:

```bash
docker push yahordubrouskipersonal/aidesk-mini:1.0.0
docker pull yahordubrouskipersonal/aidesk-mini:1.0.0
```

If the image is already on Docker Hub, pull is enough:

```bash
docker pull yahordubrouskipersonal/aidesk-mini:1.0.0
```
