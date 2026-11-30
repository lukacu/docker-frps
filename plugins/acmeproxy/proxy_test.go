package main

import (
	"bytes"
	"log"
	"net"
	"strings"
	"testing"
)

func TestRunFrontendClosedListener(t *testing.T) {
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	if err := listener.Close(); err != nil {
		t.Fatal(err)
	}

	var output bytes.Buffer
	server := &ProxyServer{Logger: log.New(&output, "", 0)}
	server.runFrontend("example.com", nil, listener)

	if !strings.Contains(output.String(), "example.com") || !strings.Contains(output.String(), "closed network connection") {
		t.Fatalf("unexpected error log: %s", output.String())
	}
}
