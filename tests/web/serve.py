import sys,functools,http.server as h
h.ThreadingHTTPServer.request_queue_size=int(sys.argv[2])
class Q(h.SimpleHTTPRequestHandler):
    def log_message(self,*a): pass
h.ThreadingHTTPServer(('127.0.0.1',int(sys.argv[1])),functools.partial(Q,directory=sys.argv[3])).serve_forever()
