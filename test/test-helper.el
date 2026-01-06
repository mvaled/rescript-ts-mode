;;; test-helper.el --- Test helper for rescript-ts-mode -*- lexical-binding: t; -*-

;;; Commentary:

;; Test helper for rescript-ts-mode tests.
;; Sets up the load path and provides helper functions for testing.

;;; Code:

(require 'ert)

;; Add package root to load-path
(let ((pkg-dir (file-name-directory
                (directory-file-name
                 (file-name-directory load-file-name)))))
  (add-to-list 'load-path pkg-dir))

(require 'rescript-ts-mode)

(defvar rescript-ts-mode-test-resources-dir
  (expand-file-name "resources"
                    (file-name-directory load-file-name))
  "Directory containing test resource files.")

(defun rescript-ts-mode-test-resource (filename)
  "Return the full path to test resource FILENAME."
  (expand-file-name filename rescript-ts-mode-test-resources-dir))

(defun rescript-ts-mode-test-buffer (content)
  "Create a temp buffer with CONTENT in rescript-ts-mode.
Returns the buffer. Caller is responsible for killing it."
  (let ((buf (generate-new-buffer "*rescript-test*")))
    (with-current-buffer buf
      (insert content)
      (when (treesit-ready-p 'rescript t)
        (rescript-ts-mode)))
    buf))

(provide 'test-helper)
;;; test-helper.el ends here
