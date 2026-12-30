use raphael_link::{Code, EndpointAddr, Error, Phone, SecretKey};
use serde_json::{Value, json};
use tokio::sync::watch;

fn error(e: Error) -> String {
    json!(e).as_str().unwrap().to_owned()
}

pub struct LivePicture {
    pub header: String,
    pub bytes: Vec<u8>,
}

#[flutter_rust_bridge::frb(opaque)]
pub struct Session {
    phone: Phone,
    record: String,
    peer: std::sync::Mutex<Option<raphael_link::Connection>>,
    stopped: watch::Sender<bool>,
    pictures: watch::Sender<()>,
}

impl Session {
    pub async fn open(
        code: Option<String>,
        saved: Option<String>,
        name: String,
    ) -> Result<Session, String> {
        let (key, address, pair) = if let Some(code) = code {
            let (address, pair) = Code::scan(code.as_bytes(), name).map_err(error)?;
            (SecretKey::generate(), address, Some(pair))
        } else {
            let (bytes, address): ([u8; 32], EndpointAddr) =
                serde_json::from_str(&saved.unwrap_or_default())
                    .map_err(|_| error(Error::Invalid))?;
            (SecretKey::from_bytes(&bytes), address, None)
        };
        let record = json!([key.to_bytes(), address]).to_string();
        let endpoint = raphael_link::bind(key, false, false).await.map_err(error)?;
        Ok(Session {
            phone: Phone::start(endpoint, address, pair, 0),
            record,
            peer: std::sync::Mutex::default(),
            stopped: watch::channel(false).0,
            pictures: watch::channel(()).0,
        })
    }

    pub async fn online(&self) -> Result<String, String> {
        tokio::select! {
            result = self.phone.connected() => result.map(|c| { *self.peer.lock().unwrap() = Some(c); self.record.clone() }).map_err(error),
            _ = self.cancelled() => Err(error(Error::Offline)),
        }
    }

    pub async fn next_event(&self) -> Option<String> {
        let peer = self.peer.lock().unwrap().clone()?;
        tokio::select! {
            event = self.phone.event() => event.map(|e| json!(e).to_string()),
            _ = peer.closed() => None,
            _ = self.cancelled() => None,
        }
    }

    pub async fn next_picture(&self) -> Option<LivePicture> {
        let mut stop = self.pictures.subscribe();
        let picture = tokio::select! {
            picture = self.phone.picture() => picture?,
            _ = stop.changed() => return None,
            _ = self.cancelled() => return None,
        };
        Some(LivePicture {
            header: picture.header.to_string(),
            bytes: picture.bytes,
        })
    }

    pub fn stop_pictures(&self) {
        self.pictures.send_replace(());
    }

    pub async fn request(&self, method: String, params: String) -> Result<String, String> {
        let params: Value = serde_json::from_str(&params).map_err(|_| error(Error::Invalid))?;
        self.phone
            .request(&method, params)
            .await
            .map(|v| v.to_string())
            .map_err(error)
    }

    pub async fn network_change(&self) {
        self.phone.network_change().await;
    }

    pub async fn foreground(&self, active: bool) {
        if active {
            self.phone.resume().await;
        } else {
            self.phone.background();
        }
    }

    pub fn stop(&self) {
        self.stopped.send_replace(true);
        self.phone.background();
    }

    async fn cancelled(&self) {
        let _ = self.stopped.subscribe().wait_for(|v| *v).await;
    }
}
