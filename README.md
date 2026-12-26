# Transcription Local Dev
This repo is how the other transcription repos share information. If it's a resource that several repositories read and is only written to by a human, it goes in this repo.

- `proto/`: Protobuf definitions
- `bruno/`: Bruno collection
- `env/`: Environment variables for local development. Never put real credentials here.
- `docker-compose.yaml`: The docker compose stack

## Repos
| Repo | Purpose |
| --- | --- |
| `transcription-server` | Users, recordings, transcriptions, chats about them, and analyses |
| `transcription-microphone` | Finds the microphones that are plugged in, and streams their audio |
| `transcription-ai` | Turns speech into text, and answers questions about it |
| `transcription-flutter-frontend` | Flutter frontend |

They work together like this:
```
app  ──▶  transcription-server  ──▶  transcription-microphone (one for each computer with microphones)
                   │
                   ├──▶  transcription-ai
                   ▼
                MongoDB
```
The app only talks to the transcription server. Other programs can call its webhooks over HTTP, to record in a room. The transcription server stays connected to every microphone server that an admin added, and saves which microphones they have. When an admin listens to a microphone, it passes the audio on.

While a room is recorded, the transcription server sends the audio of its microphone to `transcription-ai`, and saves the text that comes back. The audio is never saved. Chats about a transcription work the same way: `transcription-ai` writes the answers, and the transcription server saves them. The same goes for analyses, which answer the questions of a question tree.

## Forwarded Ports
| Host Port | Protocol | Container | Service |
| --- | --- | --- | --- |
| 8050 | MongoDB | `mongodb` | Server |
| 8081 | gRPC | `transcription-server` | Server |
| 8082 | gRPC | `transcription-microphone` | Microphone |
| 8083 | gRPC | `transcription-ai` | AI |
| 8084 | HTTP | `transcription-server` | Server, for webhooks |

The gRPC and HTTP ports come from each repo's dev container. MongoDB comes from the compose stack and is only reachable from your own machine.

## Starting the databases
From the `local-dev` directory:
```
docker network create cvc
docker compose up -d --wait
```
The network only has to be created once. The dev containers also create it.

This also makes the replica set, and the MongoDB account that the server uses, if they don't exist yet. Run `docker compose up -d --wait` again after pulling changes to `docker-compose.yaml` or `env/server/db.env`. Your data is kept.

| Account | Used by |
| --- | --- |
| `MONGO_INITDB_ROOT_USERNAME` | You, to look around, and the tests of the server |
| `MONGO_USERNAME` | The server. Can only use the `transcription` database. |

To look around in the database:
```
docker compose exec mongodb bash -c 'mongosh -u "$MONGO_INITDB_ROOT_USERNAME" -p "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin transcription'
```

## Env files
| File | Used by |
| --- | --- |
| `env/common.env` | Ports of the server, the microphone server and the AI server |
| `env/server/server.env` | Settings of the server |
| `env/server/db.env` | MongoDB and the server |

What each setting does is in the README of the repo that uses it.

## Protobuf
The directory says who a request is for:
| Directory in `proto/cvc/transcription` | Client | Server |
| --- | --- | --- |
| `<service>/<version>` | The app | `transcription-server` |
| `backend/<service>/<version>` | `transcription-server` | The other server, like `transcription-microphone` |
| `util` | Shared by all of them | |

- The app can't use anything in `backend`, and doesn't generate code for it.
- The transcription server only uses `backend` as a client. It has a test that fails if it offers one of those services.
- `backend` can import from the other directories, but they can't import from `backend`. That's why the types that both use, like `MicrophoneSettings` and `ChatChunk`, are in `microphone/v1` and `chat/v1`.
- Something the app and the transcription server both do gets its own request in each, even if they look the same.
- Don't call a directory `internal`. Go doesn't allow importing those.

After changing a `.proto` file, run `apply` in a dev container terminal to regenerate the Go code. Pressing F5 does it too. For the app, run `dart run tool/apply_proto.dart`.

## Changing something in this repo
1. Commit and push inside the `local-dev` submodule.
2. In each repo that needs the change, run `git submodule update --remote --merge`, then commit the new `local-dev` pin.

## Bruno
Open the `bruno` folder as a collection in [Bruno](https://www.usebruno.com/downloads). Any gRPC call you define should also be added there. Hosts and ports are variables on the `server`, `microphone` and `ai` folders. Requests from `backend` are in the folder of the server that they run on.

Select the `local` environment. After logging in, paste the session token into its `session-token` variable. It's a secret variable, so its value is only saved on your computer and never in this repo. Don't add it to a folder, that would save it here and override the secret one.

The same goes for API keys, with the `api-key` variable. The docs of **Get This Api Key Details** in the `apikey` folder say how to use one.
