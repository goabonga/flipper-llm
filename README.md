# LLM for the Flipper Zero

Ask questions to tiny language models that run on the Flipper Zero itself.

It is an external application for the official firmware. The models answer without a phone nor a
network, and they can be wrong: check what matters.

## Use

- Choose a model: each one knows a single subject.
- Write a question in English, of 47 characters at most, and press the ask key. Holding the delete key
  erases faster.
- Scroll the answer with up and down. Back goes to the question, which can be edited or replaced.

A model is a `.tlm` file. The ones copied to `apps_data/llm` on the SD card are added to the list, and
take the place of the ones of the application that have the same name.

## Models

They come from [goabonga/flipper-llm](https://huggingface.co/goabonga/flipper-llm) on the Hugging Face
Hub, and are trained by [hf-models](https://github.com/goabonga/hf-models).

`scripts/update-models.py` takes the ones that changed there. `models.json` keeps the commit of the Hub
that was read last, and the scores of the models taken from it.

## Development

You need [uv](https://docs.astral.sh/uv/) to build the application, and a C compiler to test it on the
computer.

- `make sdk`: get the SDK of the last official firmware
- `make all`: build `dist/llm.fap`
- `make launch`: install and start it on a Flipper connected with USB
- `make test`: run the tests, and every model, on the computer
- `make format-check` and `make lint`: check the sources, with clang-format and clang-tidy

## License

[MIT](LICENSE). The inference is derived from [llama2.c](https://github.com/karpathy/llama2.c).
