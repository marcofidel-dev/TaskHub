package com.taskhub.controller;

import com.taskhub.repository.TaskRepository;
import com.taskhub.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Registro completo por HTTP, con base de datos en memoria. */
@SpringBootTest
@AutoConfigureMockMvc
class RegisterIntegrationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private UserRepository userRepository;
    @Autowired private TaskRepository taskRepository;

    @BeforeEach
    void setUp() {
        taskRepository.deleteAll();
        userRepository.deleteAll();
    }

    @Test
    void usernameWithSpaces_isCreatedAndCanLogIn() throws Exception {
        register("andres@example.com", "  Andres   Gomez ")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.user.username").value("Andres Gomez"));

        mockMvc.perform(post("/api/v1/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"andres@example.com\",\"password\":\"Pass1234@\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.user.username").value("Andres Gomez"));
    }

    @Test
    void repeatedUsername_returnsConflictWithReason() throws Exception {
        register("uno@example.com", "Andres Gomez").andExpect(status().isCreated());
        register("dos@example.com", "Andres  Gomez")
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.message").value("Username already in use"));
    }

    private ResultActions register(String email, String username) throws Exception {
        return mockMvc.perform(post("/api/v1/auth/register")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"" + email + "\",\"username\":\"" + username + "\",\"password\":\"Pass1234@\"}"));
    }
}
