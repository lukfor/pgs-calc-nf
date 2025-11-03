FROM openjdk:17-oracle
MAINTAINER Lukas Forer <lukas.forer@i-med.ac.at>

# Install pgs-calc
ENV PGS_CALC_VERSION="1.6.2"
RUN mkdir /opt/pgs-calc
WORKDIR "/opt/pgs-calc"
RUN curl -L -O https://github.com/lukfor/pgs-calc/releases/download/v${PGS_CALC_VERSION}/pgs-calc-${PGS_CALC_VERSION}.tar.gz && \
    tar -xf pgs-calc-*.tar.gz
ENV PATH="/opt/pgs-calc:${PATH}"
