# RAG systems


## Light Rag

https://github.com/HKUDS/LightRAG

LLM_BINDING_HOST and LLM_MODEL (keep LLM_BINDING=openai for any OpenAI-compatible API), and EMBEDDING_BINDING_HOST, EMBEDDING_MODEL and EMBEDDING_DIM. EMBEDDING_DIM

Config: https://github.com/HKUDS/LightRAG#key-configuration-guide

```bash
pip install lightrag-hku[api]
lightrag-server
```

## Useful configs

```
OPENAI_LLM_MAX_TOKENS (9000)--> default max number of tokens per LLM call
VLM_OPENAI_LLM_MAX_TOKENS (20000) --> same for vllm provider
LLM_TIMEOUT (240)
### For OpenRouter reasoning control
# OPENAI_LLM_EXTRA_BODY='{"reasoning": {"enabled": false}}'
### For Qwen3 reasoning control deploy by vLLM
# OPENAI_LLM_EXTRA_BODY='{"chat_template_kwargs": {"enable_thinking": false}}'
```


## Alternative

EdgeQuake for multi-hop questions

curl -fsSL https://raw.githubusercontent.com/raphaelmansuy/edgequake/edgequake-main/quickstart.sh | sh
