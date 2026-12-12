package tg.edtch.activEducation.shared.llm.impl;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Primary;
import org.springframework.stereotype.Component;
import tg.edtch.activEducation.shared.llm.LlmException;
import tg.edtch.activEducation.shared.llm.LlmGateway;
import tg.edtch.activEducation.shared.llm.LlmRequest;
import tg.edtch.activEducation.shared.llm.LlmResponse;

/** Essaie Groq, puis Ollama lorsque le serveur local répond. */
@Component
@Primary
@RequiredArgsConstructor
@Slf4j
public class LlmGatewayRouter implements LlmGateway {

    private final GroqLlmGateway groq;
    private final OllamaLlmGateway ollama;

    @Override
    public LlmResponse complete(LlmRequest request) {
        if (groq.isAvailable()) {
            try {
                return groq.complete(request);
            } catch (Exception e) {
                log.warn("Échec Groq : {}", e.getClass().getSimpleName());
            }
        }
        if (ollama.isAvailable()) {
            return ollama.complete(request);
        }
        throw new LlmException("Aucun fournisseur LLM joignable");
    }

    @Override
    public boolean isAvailable() {
        return groq.isAvailable() || ollama.isAvailable();
    }
}
