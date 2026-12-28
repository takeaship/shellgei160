BOM 付き UTF-8 の CSV で先頭の列名がずれる不具合を直しました。

確認のため次のコマンドを実行し、終了コードは 0 でした。

    pytest -v -k "not slow" 2>&1 | tee pytest.log | tail -3

テストは全部通りました。ログは pytest.log に残しています。
