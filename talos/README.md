# CA Setup
Get root CA.

```bash
openssl ecparam -name prime256v1 -genkey -noout -out intermediate.key
openssl req -new -key intermediate.key -out intermediate.csr \
  -subj "/CN=Homelab Talos Intermediate CA/O=Schnelle Homelab"

cat > intermediate.ext << EOF
basicConstraints = critical, CA:TRUE, pathlen:0
keyUsage = critical, digitalSignature, cRLSign, keyCertSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer
EOF

openssl x509 -req -in intermediate.csr -CA root.crt -CAkey root.key -CAcreateserial \
  -out intermediate.crt -days 730 -sha256 -extfile intermediate.ext
```

Verify it worked:
```bash
openssl verify -CAfile root.crt intermediate.crt
```

Import:
```bash
kubectl create secret tls ca-key-pair \
   --cert=intermediate.crt \
   --key=intermediate.key \
   --namespace=cert-manager
```
