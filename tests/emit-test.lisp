(defpackage #:cl-microvm-packager/tests
  (:use #:cl #:rove))
(in-package #:cl-microvm-packager/tests)

(deftest image-ref-downcases-the-system
  (ok (string= "ghcr.io/egao1980/cl-microvm/hello:0.1.0"
               (cl-microvm-packager:image-ref "Hello" "0.1.0"))))

;;; #2: emit-image runs the script through process-protocol.

(defclass fake-process-backend (process-protocol:process-backend)
  ((calls :initform nil :accessor fake-calls)
   (code :initarg :code :reader fake-code)
   (out :initarg :out :reader fake-out)
   (err :initarg :err :reader fake-err)))

(defmethod process-protocol:backend-run ((backend fake-process-backend) command
                                         &rest keys &key &allow-other-keys)
  (push (cons command keys) (fake-calls backend))
  (values (fake-code backend) (fake-out backend) (fake-err backend)))

(defun %fake (&key (code 0) (out "") (err ""))
  (make-instance 'fake-process-backend :code code :out out :err err))

(deftest emit-image-runs-through-process-protocol
  (let* ((fake (%fake :out (format nil "building~%ref ghcr.io/egao1980/cl-microvm/hello:λ~%")
                      :err "warn"))
         (process-protocol:*process-backend* fake)
         (errors (make-string-output-stream))
         (ref (let ((*standard-output* (make-broadcast-stream))
                    (*error-output* errors))
                (cl-microvm-packager:emit-image :system "hello" :project "/tmp/hello/"
                                                :tag "t1"))))
    (ok (string= "ghcr.io/egao1980/cl-microvm/hello:λ" ref))
    (let ((call (first (fake-calls fake))))
      (ok (search "emit-image.sh" (first (car call))))
      (ok (equal '("hello" "/tmp/hello/" "t1" "cl-microvm:sbcl-2.6.7")
                 (rest (car call))))
      (ok (eq :string (getf (cdr call) :output))))
    (ok (search "warn" (get-output-stream-string errors)))))

(deftest emit-image-failure-signals-process-error
  (let ((process-protocol:*process-backend* (%fake :code 2 :err "boom")))
    (ok (signals (let ((*standard-output* (make-broadcast-stream))
                       (*error-output* (make-broadcast-stream)))
                   (cl-microvm-packager:emit-image :system "hello" :project "/tmp/hello/"))
                 'process-protocol:process-error))))
