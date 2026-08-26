package com.dpt.demo;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

/**
 * The original NotHarshhaa/DevOps-Projects repo had no SecurityConfig,
 * so Spring Security's default behavior locked every route behind a
 * login wall and returned 401 on all requests — including the app's
 * own login/register pages.
 *
 * This config explicitly permits all requests and disables CSRF so the
 * app's existing login/register flow works as intended. Not hardened
 * for production — a real deployment would scope this down.
 */
@Configuration
public class SecurityConfig {

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {
        http
            .csrf(csrf -> csrf.disable())
            .authorizeHttpRequests(auth -> auth
                .anyRequest().permitAll()
            );
        return http.build();
    }
}
