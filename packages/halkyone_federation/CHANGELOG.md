## 0.1.0

* ActivityPub for any server: `FederationServer` with WebFinger, NodeInfo, actors,
  follows, an outbox with retries and an inbox taking only what is proven; HTTP signatures
  (draft-cavage and RFC 9421), object proofs (FEP-8b32); blocking servers
  and limiting how much one sends (`SenderLimit`); `cleanHtml` for what strangers write;
  posts, likes and boosts (`Posts`); moving accounts; optionally signed reading;
  `SafeTransport`; a store in memory and a network for tests.
