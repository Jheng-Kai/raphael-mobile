use raphael_link::{
    Code, Connection, EndpointAddr, EndpointId, Error, Events, Gate, Pair, Request, Result,
    SecretKey, VERSION, bind, serve,
};
use serde_json::{Value, json};
use std::{
    io::{Read, Write},
    net::TcpListener,
    sync::{Arc, Mutex},
    time::{SystemTime, UNIX_EPOCH},
};

#[derive(Default)]
struct State {
    code: Option<Code>,
    key: Option<EndpointId>,
    peer: Option<Connection>,
    offline: bool,
    removed: bool,
    answered: bool,
    approved: bool,
    sent: Vec<Value>,
    reacted: bool,
    searched: bool,
    located: bool,
    settings: Value,
    model: bool,
    started: bool,
    group: Option<Value>,
    title: Option<Value>,
    member: Option<Value>,
    stream: Option<tokio::task::JoinHandle<()>>,
    watching: bool,
    held: bool,
    clicked: bool,
    returned: bool,
}

#[derive(Default)]
struct Computer {
    state: Mutex<State>,
    events: Arc<Events>,
}

fn now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_millis() as u64
}

fn history() -> Value {
    serde_json::from_str::<Value>(include_str!("../link/contract/agent.history.list.json")).unwrap()
}

macro_rules! fixture {
    ($file:literal) => {
        serde_json::from_str::<Value>(include_str!(concat!("../link/contract/", $file, ".json")))
            .unwrap()["result"]
            .clone()
    };
}

fn picture(peer: Connection) -> tokio::task::JoinHandle<()> {
    let sample: Value =
        serde_json::from_str(include_str!("../link/contract/viewer.open.json")).unwrap();
    let mut header = sample["stream"]["frame"]["header"].clone();
    header["kind"] = sample["result"]["kind"].clone();
    let bytes = serde_json::from_value(sample["stream"]["frame"]["bytes"].clone()).unwrap();
    let frame = raphael_link::Picture { header, bytes };
    tokio::spawn(async move {
        let mut first = Some(frame);
        let _ = raphael_link::send_pictures(&peer, || {
            let frame = first.take();
            async move {
                if frame.is_none() {
                    std::future::pending::<()>().await;
                }
                frame
            }
        })
        .await;
    })
}

impl Gate for Computer {
    async fn authorize(&self, peer: &Connection, pair: Option<Pair>) -> Result<()> {
        if self.state.lock().unwrap().offline {
            return Err(Error::Offline);
        }
        let mut s = self.state.lock().unwrap();
        if s.removed {
            return Err(Error::Unauthorized);
        }
        if s.key != Some(peer.remote_id()) {
            Code::consume(&mut s.code, &pair.ok_or(Error::Unauthorized)?.secret, now())?;
            s.key = Some(peer.remote_id());
        }
        s.peer = Some(peer.clone());
        Ok(())
    }

    async fn request(&self, peer: &Connection, request: Request) -> Result<Value> {
        let mut s = self.state.lock().unwrap();
        if s.removed || s.key != Some(peer.remote_id()) {
            return Err(Error::Unauthorized);
        }
        let p = request.params;
        let sample = history();
        let question = &sample["result"]["turns"][0]["owner_questions"][0];
        let permission = &sample["examples"][0]["result"]["turns"][0]["permissions"][0];
        let result = match request.method.as_str() {
            "viewer.open" if p["member_id"] == 7 && p["conversation_id"] == 42 => {
                s.watching = true;
                s.stream = Some(picture(peer.clone()));
                return Ok(fixture!("viewer.open"));
            }
            "viewer.renew" | "viewer.control" if s.watching => {
                if request.method == "viewer.control" {
                    s.held = p["held"].as_bool().ok_or(Error::Invalid)?;
                }
                let mut response = fixture!("viewer.open");
                response["held"] = json!(s.held);
                return Ok(response);
            }
            "viewer.input" if s.watching && s.held && p["kind"] == "click" => {
                s.clicked = true;
                return Ok(json!({}));
            }
            "viewer.close" if s.watching && !s.held => {
                if let Some(stream) = s.stream.take() {
                    stream.abort();
                }
                s.returned = s.clicked;
                s.watching = false;
                return Ok(json!({}));
            }
            "members.models" | "members.set_model" if p["member_id"] == 7 => {
                let mut list = fixture!("members.models");
                let low = list["sources"][0]["models"][0]["efforts"][0].clone();
                if request.method == "members.set_model" {
                    if p["model"] != low["ref"] {
                        return Err(Error::Invalid);
                    }
                    s.model = true;
                    list = fixture!("members.set_model");
                }
                if s.model {
                    list["current"] = low["ref"].clone();
                    list["effort"] = low["id"].clone();
                }
                return Ok(list);
            }
            "proactive.overview" => {
                let mut overview = fixture!("proactive.overview");
                if s.started {
                    overview["proposals"].as_array_mut().unwrap().remove(0);
                } else {
                    overview["active"] = json!([]);
                }
                return Ok(overview);
            }
            "proactive.proposal_start" if p["id"] == 12 && !s.started => {
                s.started = true;
                self.events.publish("proactive.changed", Value::Null);
                return Ok(fixture!("proactive.proposal_start"));
            }
            "proactive.task" if p["task_id"] == 23 && s.started => {
                return Ok(fixture!("proactive.task"));
            }
            "settings.get" => {
                if s.settings.is_null() {
                    s.settings = fixture!("settings.get")["settings"].clone();
                }
                return Ok(json!({"settings":s.settings}));
            }
            "settings.set" if p["key"] == "owner_name" => {
                s.settings["owner_name"] = p["value"].clone();
                self.events.publish("settings.changed", Value::Null);
                return Ok(json!({"settings":s.settings}));
            }
            "members.list" => {
                let mut members = vec![
                    json!({"id":7,"name":"Mira","role":"Planner","main_conversation_id":42,"avatar":"slime:horn-lavender","preview":"Ready."}),
                    json!({"id":8,"name":"Kai","main_conversation_id":43}),
                ];
                if let Some(member) = &s.member {
                    members.push(member.clone());
                }
                return Ok(json!({"members":members}));
            }
            "members.create" if p["name"] != "" => {
                let member = json!({"id":9,"name":p["name"],"role":p["role"],"avatar":p["avatar"],"main_conversation_id":44});
                s.member = Some(member.clone());
                return Ok(json!({"member":member}));
            }
            "messages.search" if p["query"] == "ready" => {
                s.searched = true;
                return Ok(
                    json!({"hits":[{"kind":"private","member_id":7,"conversation_id":42,"turn_id":91,"text":"Ready.","at_ms":now()}]}),
                );
            }
            "members.skills.list" => return Ok(fixture!("members.skills.list")),
            "members.library" => return Ok(json!({"files":[],"has_more":false})),
            "routines.list" if p["member_id"] == 7 => {
                let mut list = fixture!("routines.list");
                if let Some(title) = &s.title {
                    list["routines"][0]["title"] = title.clone();
                }
                return Ok(list);
            }
            "routines.list" => return Ok(json!({"routines":[]})),
            "routines.update" if p["id"] == 31 && p["title"] == "Morning ferry" => {
                s.title = Some(p["title"].clone());
                return Ok(fixture!("routines.update"));
            }
            "rooms.list" => return Ok(fixture!("rooms.list")),
            "rooms.messages" if p["room_id"] == 5 => {
                let mut page = fixture!("rooms.messages");
                if let Some(text) = &s.group {
                    page["messages"].as_array_mut().unwrap().push(json!({"id":74,"room_id":5,"thread_id":8,"member_id":null,"text":text,"created":now(),"status":"done","attachments":[],"reactions":[]}));
                }
                return Ok(page);
            }
            "rooms.send" if p["room_id"] == 5 && p["request_id"].is_string() => {
                s.group = Some(p["text"].clone());
                return Ok(fixture!("rooms.send"));
            }
            "rooms.update" => return Ok(fixture!("rooms.update")),
            "agent.react"
                if p["turn_id"] == 91
                    && p["message_key"] == "owner"
                    && p["emoji"] == "👍"
                    && p["active"] == true =>
            {
                s.reacted = true;
                return Ok(fixture!("agent.react"));
            }
            "agent.history.side.list" => return Ok(json!({"chats":[]})),
            "conversations.list" if p["member_id"] == 7 => {
                return Ok(fixture!("conversations.list"));
            }
            "conversations.list" => {
                let id = p["member_id"].as_u64().ok_or(Error::Invalid)?;
                return Ok(
                    json!({"conversations":[{"id":35+id,"member_id":id,"viewer_available":false}]}),
                );
            }
            "agent.history.list" if p["member_id"] != 7 => return Ok(json!({"turns":[]})),
            "agent.history.list" => {
                let mut first = json!({"id":91,"member_id":7,"conversation_id":42,"question":"Day trip","text":"Ready.","status":"done"});
                if p["around_id"] == 91 {
                    s.located = true;
                }
                if s.reacted {
                    first["reactions"] = json!({"owner":["👍"]});
                }
                if !s.answered {
                    first["owner_questions"] = json!([question]);
                }
                if s.answered && !s.approved {
                    first["permissions"] = json!([permission]);
                }
                let mut turns = vec![first];
                turns.extend(s.sent.iter().enumerate().map(|(i,item)|json!({"id":92+i,"member_id":7,"conversation_id":42,"question":item["text"],"text":"Received","status":"done"})));
                json!({"turns":turns,"delta":true})
            }
            "agent_ask_text" => {
                if !p["request_id"].is_string() {
                    return Err(Error::Invalid);
                }
                let index = s
                    .sent
                    .iter()
                    .position(|v| v["request_id"] == p["request_id"])
                    .unwrap_or_else(|| {
                        s.sent.push(p);
                        s.sent.len() - 1
                    });
                json!({"turn_id":92+index,"conversation_id":42})
            }
            "owner_questions.answer"
                if !s.answered && p["id"] == question["id"] && p["answer"] == json!(["Friday"]) =>
            {
                s.answered = true;
                json!({"accepted":true})
            }
            "agent_question_answer"
                if s.answered
                    && !s.approved
                    && p["id"] == permission["id"]
                    && p["approved"] == true
                    && p["digest"] == permission["digest"] =>
            {
                s.approved = true;
                json!({})
            }
            "agent_question_open"
            | "cache.removed"
            | "background.waiting.list"
            | "members.read" => return Ok(json!({})),
            _ => return Err(Error::Invalid),
        };
        if request.method != "agent.history.list" {
            self.events.publish("agent.turn",json!({"member_id":7,"conversation_id":42,"turn_id":result["turn_id"].as_u64().unwrap_or(91)}));
        }
        Ok(result)
    }
}

#[tokio::main(flavor = "current_thread")]
async fn main() {
    let host = bind(SecretKey::generate(), true, true).await.unwrap();
    let computer = Arc::new(Computer::default());
    let id = host.id();
    let port = host.addr().ip_addrs().next().unwrap().port();
    tokio::spawn(serve(host, computer.clone(), computer.events.clone()));
    tokio::task::spawn_blocking(move || {
        let control = TcpListener::bind("127.0.0.1:0").unwrap();
        println!("{}", control.local_addr().unwrap().port());
        for stream in control.incoming() {
            let mut stream = stream.unwrap();
            let mut action = [0u8];
            stream.read_exact(&mut action).unwrap();
            let mut s = computer.state.lock().unwrap();
            let result = match action[0] {
                b'a' | b'i' => {
                    let host = if action[0] == b'a' {
                        [10, 0, 2, 2]
                    } else {
                        [127, 0, 0, 1]
                    };
                    let code = Code {
                        address: EndpointAddr::new(id).with_ip_addr((host, port).into()),
                        format: VERSION,
                        expires_ms: now() + 180000,
                        secret: SecretKey::generate().to_bytes(),
                    };
                    let value = json!(code);
                    s.code = Some(code);
                    value
                }
                b'd' | b'x' => {
                    s.offline = action[0] == b'd';
                    s.removed = !s.offline;
                    if let Some(peer) = s.peer.take() {
                        peer.close(0u32.into(), b"closed");
                    }
                    json!({"started":s.started,"model":s.model,"watched":s.clicked,"returned":s.returned,"approved":s.approved,"answered":s.answered,"sent":s.sent.len(),"reaction":s.reacted,"located":s.located,"searched":s.searched,"group":s.group,"title":s.title,"member":s.member.is_some()})
                }
                b'n' => {
                    let old = s.settings["owner_name"].clone();
                    s.settings["owner_name"]=json!("Robin");
                    computer.events.publish("settings.changed",Value::Null);
                    json!({"owner_name":old})
                }
                b'u' => {
                    s.offline = false;
                    json!(true)
                }
                _ => break,
            };
            writeln!(stream, "{result}").unwrap();
        }
    })
    .await
    .unwrap();
}
